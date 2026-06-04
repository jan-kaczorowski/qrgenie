# QR Genie

> Editable QR codes for real-world business materials — dynamic codes you can change
> after printing, simple hosted landing pages, honest analytics, and a trust-first
> lifecycle (no surprise expiry).

A decoupled **Rails 8 API** (SQLite) + **SvelteKit SPA** (Tailwind v4 + DaisyUI),
deployable as a single container with **Kamal**. The design system and views are a
faithful implementation of the approved `conceptual/design/` mockups.

## Architecture

```
frontend/   SvelteKit SPA (Svelte 5 runes, adapter-static), Tailwind v4 + DaisyUI,
            qr-code-styling for live previews. Talks to the API over /api/v1.
backend/    Rails 8 API-only. Devise-JWT auth, real scannable QR rendering (rqrcode →
            styled SVG/PNG/PDF), dynamic redirect (/r/:slug) + scan analytics,
            hosted landing pages (/p/:slug). SQLite + Solid Queue.
docs/       views.md (view division + business flow) and api.md (REST contract).
conceptual/ product brief + the source design files.
```

In **dev** the two run separately (Rails `:3000`, Vite `:5173` proxies the API).
In **production** the SPA is built and served from Rails `public/`, so Kamal ships
one container. See `docs/views.md` and `docs/api.md`.

## Run it locally

Prereqs: Ruby 3.3+, Bun, SQLite.

```bash
# 1. backend
cd backend
bundle install
bin/rails db:create db:migrate db:seed     # seeds demo data + ~600 scans
# 2. frontend (new terminal)
cd ../frontend
bun install
# 3. start both (from repo root)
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

Config in `backend/config/deploy.yml` (mirrors the existing fleet: ECR registry,
SQLite volume, Solid Queue in Puma, Let's Encrypt). The build compiles the SPA and
serves it from Rails. It is operational pending only **SSH access + a DNS A record**
for the chosen host.

```bash
cd backend
bin/kamal setup     # first deploy
bin/kamal deploy    # subsequent deploys
```

## Scope notes

- Payments are intentionally **out of scope** — billing/pricing are UI only.
- IP→geo is best-effort/stubbed; wire in MaxMind GeoIP for production city/country.
