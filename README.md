# QR Genie

> Editable QR codes for real-world business materials — dynamic codes you can change
> after printing, simple hosted landing pages, honest analytics, and a trust-first
> lifecycle (no surprise expiry).

A decoupled **Rails 8 API** (PostgreSQL) + **SvelteKit SPA** (Tailwind v4 + DaisyUI),
deployable as a single container with **Kamal**. The design system and views are a
faithful implementation of the approved `conceptual/design/` mockups.

## Architecture

```
frontend/   SvelteKit SPA (Svelte 5 runes, adapter-static), Tailwind v4 + DaisyUI,
            qr-code-styling for live previews. Talks to the API over /api/v1.
backend/    Rails 8 API-only. Devise-JWT auth, real scannable QR rendering (rqrcode →
            styled SVG/PNG/PDF), dynamic redirect (/r/:slug) + scan analytics,
            hosted landing pages (/p/:slug). PostgreSQL + Solid Queue.
docs/       views.md (view division + business flow) and api.md (REST contract).
conceptual/ product brief + the source design files.
```

In **dev** the two run separately (Rails `:3000`, Vite `:5173` proxies the API).
In **production** the SPA is built and served from Rails `public/`, so Kamal ships
one container. See `docs/views.md` and `docs/api.md`.

## Run it locally

Prereqs: Ruby 3.3+, Bun, Docker (runs the local Postgres). PostgreSQL is used in
every environment — dev/test via the Dockerized `db` service (`compose.yaml`),
production via Miget Managed Postgres.

```bash
# 1. start Postgres (dev/test database)
docker compose up -d db
# 2. backend
cd backend
bundle install
bin/rails db:prepare db:seed     # creates DB, migrates, seeds demo data + ~600 scans
# 3. frontend (new terminal)
cd ../frontend
bun install
# 4. start both (from repo root — also brings up Postgres)
cd .. && bin/dev
```

Open **http://localhost:5173**. Sign in with the seeded demo account:

- **Email:** `demo@qrgenie.io`
- **Password:** `password123`

(`bin/dev` runs both servers; install `overmind`/`foreman` for nicer multiplexing.)

## Tests

```bash
cd backend  && bundle exec rspec      # request specs cover every route
cd frontend && bun run test           # component/unit tests (vitest)
```

## Deploy (Kamal)

Config in `backend/config/deploy.yml` targets **Miget** (a Kamal-compatible PaaS):
Miget container registry, Managed Postgres (`DATABASE_URL`), and Miget-managed TLS.
The build compiles the SPA and serves it from Rails as a single container. Before
the first deploy, export the registry password + DB URL (referenced by
`.kamal/secrets`):

```bash
export MIGET_REGISTRY_PASSWORD=...   # from the Miget dashboard
export DATABASE_URL=...              # Miget Managed Postgres internal URL
cd backend
kamal setup     # first deploy
kamal deploy    # subsequent deploys
```

## Scope notes

- Payments are intentionally **out of scope** — billing/pricing are UI only.
- IP→geo is best-effort/stubbed; wire in MaxMind GeoIP for production city/country.
