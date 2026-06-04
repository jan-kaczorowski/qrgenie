# qr-online.pl — Competitive Analysis

**URL:** https://qr-online.pl  
**Category:** Polish-market QR Code Generator (SMB-focused)

---

## 1. Main Page Look & Feel

The homepage is clean, educational, and locally-oriented. Strong Polish-language content throughout with an illustrated hero section (QR cube graphic). The site positions itself partly as an **information resource** about QR technology and partly as a generator. Navigation includes: Generator, Read QR, Blog, FAQ, and a "Moje konto" (My account) area. The overall aesthetic is professional but not cutting-edge — functional and trustworthy rather than slick. Corporate green-ish tones.

A notable homepage section advertises **sister services**: `cqr.pl` (event check-in with QR invitations) and `dqr.pl` (advanced dynamic QR management), suggesting qr-online.pl is the top-of-funnel brand for a broader ecosystem.

---

## 2. Main Features

- **Free QR generator** — accessible without account
- **Account system** — unlocks advanced features
- **Basic customization** — colors, logo, basic style
- **Static QR codes** — primary free offering
- **Dynamic QR codes** — via the sister service `dqr.pl`
- **Scan statistics** — scan count, location of scanner
- **QR reading / decoder** — scan/upload a QR to decode it (unique differentiator)
- **Blog** — educational QR content in Polish
- **Event QR system** — via `cqr.pl` (guest list management, invitations, verification app)

---

## 3. Supported QR Code Types

From the generator navigation and homepage:

- URL (address www)
- vCard (e-wizytówka / digital contact card)
- Bank transfer / payment QR (Polish BLIK/bank-standard)
- Text
- Implied: Email, SMS, Wi-Fi (standard types for Polish market)

**Notably:** Bank transfer / payment QR is a differentiator targeting the Polish market specifically (Polish standard QR payment codes used for bank transfers are a widespread and practical local use case).

---

## 4. General Flow

1. Visit homepage → click "Generator kodów" or use quick links (URL, vCard, Transfer, Other)
2. Fill in content on the generator page (no account needed for basic static QR)
3. Download QR code
4. For advanced features, customization, stats: sign up / log in
5. Dynamic QR codes redirect to the `dqr.pl` service

The free-generator-first flow is the most frictionless approach in this competitive set — no sign-up required for a basic static code.

---

## 5. Monetization Model

The **pricing** (`cennik`) section exists but the model appears modest:
- Free basic generator as traffic acquisition
- Paid account plans for advanced/dynamic features (pricing details require visiting the pricing page)
- The site is owned by **Radeal Sp. z o.o.**, a Polish web/app development studio — suggesting the QR tool is partly a showcase/lead-gen for their agency services as well

B2B / custom implementations appear to be a revenue stream ("Masz pomysł na zastosowanie kodów QR? Skontaktuj się" — contact us for custom implementations). The ecosystem approach (qr-online.pl + dqr.pl + cqr.pl) broadens monetization surface.

---

## 6. API

**Not prominently offered** in the main navigation or homepage. No dedicated API documentation page found. Likely not an API-first platform.

---

## 7. Login / Authentication Options

- Email + password (standard account at `qr-online.pl/app/register`)
- No visible OAuth (Google/Facebook) login

---

## Key Strengths

- **Fully Polish-language** — local market positioning
- **Bank transfer QR** — unique type for Polish payment use cases (widely used in Poland)
- **QR decoder built in** — adds utility beyond generation
- **No sign-up required** for basic QR — lowest entry friction in the set
- **Ecosystem of sister services** — event management, advanced dynamic QR

## Key Weaknesses / Risks

- Limited international reach / scalability
- No visible API — misses developer segment
- Design feels slightly dated vs. international competitors
- Dynamic QR and advanced features scattered across separate domains (dqr.pl, cqr.pl) — confusing UX
- No bulk generation or marketing analytics visible
