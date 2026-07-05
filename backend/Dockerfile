# syntax=docker/dockerfile:1
# check=error=true

# Integrated production image for QR Genie.
# BUILD CONTEXT IS THE REPO ROOT (see config/deploy.yml builder.context: ..), so
# paths below are repo-relative: backend/ for the Rails API, frontend/ for the SPA.
#
#   docker build -f backend/Dockerfile -t qrgenie ..
#   docker run -d -p 80:80 -e RAILS_MASTER_KEY=<config/master.key> qrgenie
#
# Kamal drives this automatically.

# Global build arg (must precede the first FROM to be usable in every stage).
# Keep in sync with backend/.ruby-version.
ARG RUBY_VERSION=3.3.7

# ──────────────────────────────────────────────────────────────────────────
# Stage 1: build the SvelteKit SPA with Bun → static bundle in /fe/build
# ──────────────────────────────────────────────────────────────────────────
FROM oven/bun:1 AS frontend
WORKDIR /fe
# Per-instance config baked into the static SPA (Vite exposes VITE_* from the
# environment). qrgenie.io → en ; skanuj.io → pl + PL region. Keep the backend
# DEFAULT_LOCALE/AVAILABLE_LOCALES/QRGENIE_REGION env in sync (deploy.yml).
ARG VITE_DEFAULT_LOCALE=en
ARG VITE_AVAILABLE_LOCALES=en,pl
ARG VITE_QRGENIE_REGION=PL
ENV VITE_DEFAULT_LOCALE=$VITE_DEFAULT_LOCALE \
    VITE_AVAILABLE_LOCALES=$VITE_AVAILABLE_LOCALES \
    VITE_QRGENIE_REGION=$VITE_QRGENIE_REGION
COPY frontend/package.json frontend/bun.lock ./
RUN bun install --frozen-lockfile
COPY frontend/ ./
RUN bun run build

# ──────────────────────────────────────────────────────────────────────────
# Stage 2: Rails base
# ──────────────────────────────────────────────────────────────────────────
FROM docker.io/library/ruby:${RUBY_VERSION}-slim AS base

# Rails app lives here
WORKDIR /rails

# Install base packages. postgresql-client provides libpq (runtime for the pg
# gem) + psql (for the `dbc`/dbconsole alias).
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y curl libjemalloc2 libvips postgresql-client && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Set production environment
ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development"

# ──────────────────────────────────────────────────────────────────────────
# Stage 3: build gems + assemble the app (including the SPA)
# ──────────────────────────────────────────────────────────────────────────
FROM base AS build

# Install packages needed to build gems (libpq-dev compiles the pg gem).
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libyaml-dev pkg-config libpq-dev && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Install application gems
COPY backend/Gemfile backend/Gemfile.lock ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    bundle exec bootsnap precompile --gemfile

# Copy the Rails application code
COPY backend/ .

# Fetch the free DB-IP IP-to-Country database (CC-BY-4.0) for scan geolocation.
# Best-effort: an offline build still succeeds, country lookup just stays
# disabled (GeoIp returns nil when the file is absent). Tries the current month,
# then the previous one.
RUN set -e; mkdir -p db/geoip; \
    for ym in "$(date -u +%Y-%m)" "$(date -u -d '1 month ago' +%Y-%m 2>/dev/null || echo '')"; do \
      [ -n "$ym" ] || continue; \
      if curl -fsSL "https://download.db-ip.com/free/dbip-country-lite-${ym}.mmdb.gz" -o /tmp/geoip.gz; then \
        gzip -dc /tmp/geoip.gz > db/geoip/dbip-country-lite.mmdb && rm -f /tmp/geoip.gz && \
        echo "geoip: fetched ${ym} build" && break; \
      fi; \
    done || echo "geoip: DB fetch skipped (offline build) — country geolocation disabled"

# Drop the built SPA into public/ so Rails (via Thruster) serves it statically,
# with index.html as the client-side-routing fallback.
COPY --from=frontend /fe/build ./public

# Precompile bootsnap code for faster boot times
RUN bundle exec bootsnap precompile app/ lib/

# ──────────────────────────────────────────────────────────────────────────
# Final image
# ──────────────────────────────────────────────────────────────────────────
FROM base

# Copy built artifacts: gems, application (with SPA in public/)
COPY --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --from=build /rails /rails

# Run and own only the runtime files as a non-root user for security
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash && \
    chown -R rails:rails db log storage tmp public
USER 1000:1000

# Entrypoint prepares the database.
ENTRYPOINT ["/rails/bin/docker-entrypoint"]

# Start server via Thruster by default, this can be overwritten at runtime
EXPOSE 80
CMD ["./bin/thrust", "./bin/rails", "server"]
