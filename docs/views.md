# QR Genie — View Division & Business Flow

This document divides the approved design into logical views and chains them into
the business flow described in `conceptual/qr_genie_brief_v1.md`. It is the
contract the frontend agents build against. Source design lives in
`conceptual/design/` (`index.html`, `create.html`, `qrgenie.css`, `colors_and_type.css`).

## Product thesis (from the brief)

> Editable QR codes for real-world business materials — dynamic codes you can
> change after printing, simple hosted landing pages, honest analytics, and a
> trust-first lifecycle (no surprise expiry).

The whole UI must reinforce that thesis. The acquisition engine is the free public
generator; the paid core is the dynamic-QR dashboard + hosted pages + analytics.

## The chained business flow

```
PUBLIC                              CONVERSION                 APP (authed)
───────────────────────────────    ──────────────────────     ────────────────────────────
/ (home, live builder)        ┐
/qr-code-generator/:type      ├──► "Make it editable" ──► /signup ──► /app (dashboard)
  static QR → instant download┘     (static→dynamic upsell)              │
                                                                          ├─► /app/create  (static|dynamic)
/pricing  /static-vs-dynamic  ─────► /signup ───────────────────────────►│
/what-happens-if-i-cancel (trust)                                         ├─► /app/qr-codes        (manage)
/use-cases/* (vertical SEO)                                               │     └─ /app/qr-codes/:id (edit dest, history, scans)
                                                                          ├─► /app/campaigns       (folders)
RUNTIME (the printed code is scanned)                                     ├─► /app/landing-pages   (hosted page editors)
  /r/:slug  ─ 302 → current destination (+ scan logged) ◄────────────────┤     points at ─► /p/:slug (hosted page)
  /p/:slug  ─ hosted landing page render (+ scan logged)                  ├─► /app/analytics       (proof it works)
                                                                          ├─► /app/settings
                                                                          └─► /app/billing (UI only — payments out of scope)
```

Key chain: **create → (download free | make dynamic) → manage → the code is scanned
at `/r/:slug` → destination is editable forever → analytics prove the print worked.**

## Public / marketing views  (SvelteKit `(marketing)` group — design CSS)

| Route | View | Source / notes |
|---|---|---|
| `/` | Homepage | Full port of `index.html`: header, hero + **live builder card**, trust strip, "editable after printing" split, QR type grid (10 types), dark lifecycle/trust + lifetime-lock card, hosted-page phones (menu/vCard/payment), analytics dashboard mock, pricing (4 tiers), FAQ accordion, final CTA, footer. |
| `/qr-code-generator` | Generator workspace | Port of `create.html`: type chooser, content form (per-type schema), design panel, sticky preview rail, static↔dynamic toggle + upsell. |
| `/qr-code-generator/[type]` | Type-targeted generator | Same workspace pre-selected to `url\|pdf\|menu\|vcard\|wifi\|whatsapp\|event\|links\|payment\|text` for SEO. |
| `/pricing` | Pricing | The 4 plan cards (Free/Starter/Business/Agency) at full page + FAQ. |
| `/static-vs-dynamic-qr` | Education | Static vs dynamic explainer (reinforces dynamic value). |
| `/what-happens-if-i-cancel` | Trust / lifecycle | The honest-cancellation policy (the dark lifecycle section as a full page). |
| `/use-cases/[slug]` | Vertical landing | `agencies\|restaurants\|events\|invoices` — tailored hero + relevant types. |
| `/login`, `/signup` | Auth | Email+password (Devise-JWT). On success → `/app`. |

## App views  (SvelteKit `(app)` group, `/app/*` — Tailwind + DaisyUI, brand theme; route-guarded)

| Route | View | Core actions |
|---|---|---|
| `/app` | Dashboard | KPI row (codes, scans, dynamic count), recent codes, recent scans, quick "Create". |
| `/app/create` | Create workspace | Same builder as public, plus **Save to dashboard**; static or dynamic. |
| `/app/qr-codes` | Code list | Search/filter by campaign + type + mode; row = preview, name, type, mode tag, scans; actions: download, pause/unpause, duplicate, delete. |
| `/app/qr-codes/[id]` | Code detail | **Edit destination** (with redirect-history timeline, the design's redirect-row), pause/unpause, schedule redirect, re-download (PNG/SVG/PDF), per-code scan analytics, lifetime-redirect-lock CTA. |
| `/app/campaigns` | Campaigns/folders | Create/rename/color folders; move codes; per-campaign scan totals. |
| `/app/landing-pages` | Hosted pages | List + create editors for templates: **menu, vCard, PDF, event, payment**. Each publishes to `/p/:slug` and can be bound to a dynamic code. |
| `/app/analytics` | Analytics | The `dash` component for real data: scans-over-time chart, KPIs, top countries, device donut, top codes, campaign comparison, CSV export. |
| `/app/settings` | Settings | Profile, workspace name, plan summary, data export. |
| `/app/billing` | Billing | Plan cards + current plan (UI only; **no payment processing** per scope). |

## Runtime views  (served by Rails, public)

| Route | Behaviour |
|---|---|
| `/r/:slug` | Dynamic-code resolver. 302 → current `destination`. Logs a `Scan` (UA→device/os, IP→country/city best-effort, referrer). In safe-mode (cancelled) still redirects; editing/analytics paused. |
| `/p/:slug` | Hosted landing page. Server-renders the template (menu/vCard/PDF/event/payment) using the phone-screen design, mobile-first. Logs a `Scan`. vCard offers `.vcf` download; payment offers copy-to-clipboard + bank-transfer QR. |

## Static vs dynamic semantics (must be consistent everywhere)

- **Static**: content encoded directly into the matrix; never expires; no tracking; free; download PNG/SVG/(PDF).
- **Dynamic**: matrix encodes `https://<host>/r/:slug`; destination editable anytime; scans tracked; requires account. Same printed code survives destination changes. Cancelling → safe-mode (keeps redirecting). Lifetime-redirect-lock guarantees a code forever.

## Design system anchors (do not drift)

- Tokens: `conceptual/design/colors_and_type.css` → `src/lib/styles/tokens.css`.
- Marketing components: `qrgenie.css` → `src/lib/styles/qrgenie.css` (reuse classes verbatim).
- Fonts: Geist (sans), Instrument Serif (display headlines), JetBrains Mono (mono/URLs).
- Brand gradient `--gradient-brand` (#00D292→#01B5B1→#0176E4); ink `#030A17`; paper `#F3F6FB`.
- Icons: `@lucide/svelte` (design uses lucide).
- The design's `qr-engine.js` is a **fake** visual generator — replaced by real encoding (backend `rqrcode` + `$qr` styled renderer / `qr-code-styling` preview).
