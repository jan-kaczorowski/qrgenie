# QR Genie — API Contract (v1)

Rails serves three surfaces from one app:

1. **`/api/v1/*`** — JSON API consumed by the Svelte SPA (JWT auth).
2. **`/r/:slug`**, **`/p/:slug`** — public runtime (redirect + hosted pages), HTML/302.
3. **`/up`** — health check. Built SPA is served from `public/` with index.html fallback.

All API responses are JSON. Auth uses **Devise + devise-jwt**: the JWT is returned in
the `Authorization: Bearer <token>` response header on login/signup and must be sent
back on authed requests. Body shape: `{ "data": ... }` for success, `{ "errors": [...] }`
for failures. Timestamps are ISO8601. **All resource `id`s (and `*_id` references)
are UUID v4 strings**, e.g. `"fd7da922-2d96-4af1-b559-7f6010b0ce81"`.

## Auth

| Method | Path | Body | Returns |
|---|---|---|---|
| POST | `/api/v1/signup` | `{ user: { email, password, name } }` | `201` `{ data: User }` + `Authorization` header |
| POST | `/api/v1/login` | `{ user: { email, password } }` | `200` `{ data: User }` + `Authorization` header |
| DELETE | `/api/v1/logout` | — | `200` |
| GET | `/api/v1/me` | — (authed) | `200` `{ data: User }` |

`User = { id, email, name, plan: "free"|"starter"|"business"|"agency", created_at }`

## QR codes  (authed)

| Method | Path | Notes |
|---|---|---|
| GET | `/api/v1/qr_codes` | List current user's codes. Query: `campaign_id`, `type`, `mode`, `q`, `page`. |
| POST | `/api/v1/qr_codes` | Create. Body: `QrCodeInput`. |
| GET | `/api/v1/qr_codes/:id` | Show (includes `redirect_histories`). |
| PATCH | `/api/v1/qr_codes/:id` | Update name/design/content; for dynamic, `destination` (records a RedirectHistory). |
| DELETE | `/api/v1/qr_codes/:id` | Destroy. |
| POST | `/api/v1/qr_codes/:id/duplicate` | Clone (new slug). |
| POST | `/api/v1/qr_codes/:id/pause` | status→paused. |
| POST | `/api/v1/qr_codes/:id/unpause` | status→active. |
| GET | `/api/v1/qr_codes/:id/analytics` | Per-code scan analytics (see Analytics shape). |

```
QrCodeInput = {
  name: string,
  qr_type: "url"|"pdf"|"menu"|"vcard"|"wifi"|"whatsapp"|"event"|"links"|"payment"|"text",
  mode: "static"|"dynamic",
  content: object,            // per-type fields (see "Content schemas")
  design: { fg: "gradient"|"#hex", style: "square"|"rounded"|"dots", frame_label: string, logo: boolean },
  destination?: string,       // dynamic only: where /r/:slug points now
  campaign_id?: string,       // UUID
  landing_page_id?: string    // UUID
}

QrCode = QrCodeInput & {
  id, slug, status: "active"|"paused"|"safe_mode",
  short_url: string,          // absolute https://host/r/:slug  (what a dynamic code encodes)
  encoded_value: string,      // what the matrix actually encodes (short_url for dynamic, built payload for static)
  scan_count: number, last_scan_at: string|null,
  redirect_locked: boolean,   // lifetime redirect lock
  created_at, updated_at,
  redirect_histories?: [{ id, from_value, to_value, created_at }]
}
```

## QR image rendering  (public — powers the generator downloads & previews)

Real, scannable encoding via `rqrcode`, styled to match the design (square/rounded/dots,
solid or brand gradient, optional center logo, optional frame label baked into export).

| Method | Path | Returns |
|---|---|---|
| GET | `/api/v1/qr.svg` | `image/svg+xml` |
| GET | `/api/v1/qr.png` | `image/png` |
| GET | `/api/v1/qr.pdf` | `application/pdf` (print-ready) |

Query params (all optional except `data`):
`data` (string to encode), `style=square|rounded|dots`, `fg=gradient|<hex>` (url-encoded `#`),
`frame=<label>`, `logo=true|false`, `size=<px>` (png), `ecc=l|m|q|h` (default `m`, `h` when logo).
For long payloads (vCard/menu) use `POST /api/v1/qr.(svg|png|pdf)` with the same params as a JSON body.

The SPA also renders an **instant browser preview** with `qr-code-styling` using the same
`data`/style/color/logo, so preview and server export stay visually consistent.

## Campaigns  (authed)  — `/api/v1/campaigns`  CRUD

`Campaign = { id, name, color, qr_codes_count, scan_count, created_at }`

## Landing pages  (authed)  — `/api/v1/landing_pages`  CRUD

```
LandingPage = {
  id, slug, template: "menu"|"vcard"|"pdf"|"event"|"payment",
  title, data: object,        // template-specific (see Content schemas)
  published: boolean, public_url: string,   // https://host/p/:slug
  created_at, updated_at
}
```

## Analytics  (authed)  — `GET /api/v1/analytics?range=7d|14d|30d|90d`

```
Analytics = {
  totals: { scans, unique_scans, mobile_pct },
  series: [{ date, scans }],                 // for the bar chart
  top_countries: [{ name, scans, pct }],
  devices: [{ type: "mobile"|"tablet"|"desktop", pct }],
  top_codes: [{ id, name, scans }],
  campaigns: [{ id, name, scans }]
}
```
`GET /api/v1/analytics.csv` → CSV export.

## Runtime (public, served by Rails — not under /api)

| Method | Path | Behaviour |
|---|---|---|
| GET | `/r/:slug` | Look up dynamic QrCode by slug → log Scan → `302` to `destination` (or landing page). Paused → friendly "paused" page. Unknown → 404. |
| GET | `/p/:slug` | Render hosted LandingPage by slug (mobile template) → log Scan. `/p/:slug.vcf` returns a vCard file. |
| GET | `/up` | `200` health check. |

`Scan = { id, qr_code_id, scanned_at, country, city, device_type, os, referrer }`
(IP→geo is best-effort/stubbed; device/os parsed from User-Agent.)

## Content schemas (per `qr_type`, stored in `content`/landing `data`)

- **url**: `{ url }`
- **pdf**: `{ title, file_url }`
- **menu**: `{ restaurant, hours, address, phone, instagram, sections:[{ name, items:[{ name, desc, price }] }] }`
- **vcard**: `{ name, role, company, phone, email, website, address }`
- **wifi**: `{ ssid, password, security: "WPA2"|"WPA3"|"WEP"|"nopass", hidden }`  → encodes `WIFI:T:..;S:..;P:..;;`
- **whatsapp**: `{ phone, message }` → encodes `https://wa.me/<phone>?text=...`
- **event**: `{ title, starts_at, ends_at, location, registration_url }` → encodes VEVENT/ICS or hosted page
- **links**: `{ title, links:[{ label, url }] }`
- **payment**: `{ payee, iban (or account), amount, reference, nip?, currency? }` → bank-transfer QR, **region-aware**:
  PL instance → **Polish ZBP 2D** string (`NIP|PL|NRB|grosze|name≤20|title≤32|||`, recognised by PL banking apps);
  EU instance → **SEPA EPC069-12** "BCD" string. Region is set per instance (`QRGENIE_REGION` backend / `VITE_QRGENIE_REGION` frontend; both default `PL`). Encoders are mirrored in `qr/schema.ts` and `QrPayloadEncoder`.
- **text**: `{ text }`

## Additions — file upload, data export (v1.1)

### Landing-page PDF file (Active Storage)
`LandingPage` has `has_one_attached :file`. Dev uses the Disk service; prod uses S3
(`ACTIVE_STORAGE_SERVICE=amazon` + AWS env). Multipart, authed:

| Method | Path | Body | Returns |
|---|---|---|---|
| PUT | `/api/v1/landing_pages/:id/file` | multipart `file=<pdf>` | `200` `{ data: LandingPage }` |
| DELETE | `/api/v1/landing_pages/:id/file` | — | `200` `{ data: LandingPage }` |

Validation: `application/pdf` only, max ~20 MB. `LandingPage` gains `file_url`
(absolute, nullable) and `file_name` (nullable). The `/p/:slug` `pdf` template
renders title + description + a "Download PDF" button → `file_url`.

### Data export (GDPR "export anything")
| Method | Path | Returns |
|---|---|---|
| GET | `/api/v1/export` | `200` `application/json`, `Content-Disposition: attachment; filename="qr-genie-export-<date>.json"` |

Body: `{ exported_at, user:{email,name,plan}, campaigns:[...], landing_pages:[...],
qr_codes:[{ ...flat fields incl slug, short_url, encoded_value, destination,
scan_count, redirect_histories:[...] }] }`. Settings "Export my data" calls this
with the JWT and triggers a blob download.

### Campaign assignment at create
No new endpoint — `POST /api/v1/qr_codes` already permits `campaign_id`. The
`/app/create` flow adds a campaign `<select>` (from `GET /api/v1/campaigns`) and
sends `campaign_id` in the create body.
