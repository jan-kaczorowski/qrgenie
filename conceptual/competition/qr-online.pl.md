# QR-Online.pl Analysis

**URL:** https://www.qr-online.pl

---

## 1) Main Page Look & Feel

- Polish-language website focused on Polish market
- Traditional server-rendered HTML (not SPA), content-focused
- Navigation: Generator kodów, Odczytaj kod, O kodach QR, Kody QR dynamiczne, FAQ, Blog, Kontakt, Moje konto
- Educational tone — explains what QR codes are, their history, and use cases
- Two-column layout with text content and CTAs
- Color scheme: blue/white with standard web styling
- Also offers related services: Check-in QR (event management) and Dynamic QR codes
- Operated by: **Radeal Sp. z o.o.** (Polish company)

## 2) Main Features

- **Free QR code generator** (basic, without account)
- **Dynamic QR codes** (with account) — editable links after printing
- **Scan statistics** — daily stats, history for one year
- **Location tracking** — approximate location of scanning devices
- **Bulk generation** — mass V-card and URL code creation (100–500 at once depending on plan)
- **Multi-user accounts** — up to 5 users per account
- **30-day free trial** of premium features
- **Related services**:
  - **Check-in QR** (cqr.pl) — event attendance management with invitations, guest list verification via dedicated mobile app, attendance reports
  - **Dynamic QR codes** (dqr.pl) — standalone service for dynamic QR management

## 3) Supported QR Code Types

1. **Adres URL** (URL/Website link)
2. **E-wizytówka** (vCard/electronic business card)
3. **Przelew bankowy** (bank transfer/payment)
4. **Oraz inne** (and others — generic other types)

The free generator focuses on URL and vCard primarily. Dynamic QR codes support more types.

## 4) General User Flow

1. **Landing page** → educational content about QR codes with CTA to generator
2. **Free generator** (no account needed) → create basic static QR codes
3. **Account creation** → 30-day free trial of all features
4. **Dashboard** ("Moje konto") → manage codes, view stats
5. **Dynamic codes** → edit target URLs without reprinting
6. **Scaling up** → choose paid plan based on number of codes needed

## 5) Monetization Model

**Subscription plans** (pricing in PLN, netto + VAT 23%):
| Plan    | Monthly (net) | Yearly (net) | Dynamic QR limit | Static QR limit | Users |
|---------|--------------|--------------|-----------------|----------------|-------|
| MINI    | 12 zł        | 80 zł/rok    | 5               | 5              | 1     |
| START   | 29 zł        | 278 zł/rok   | 50              | 50             | 2     |
| EXT     | 59 zł        | 559 zł/rok   | 100             | 100            | 3     |
| PRO     | 79 zł        | 760 zł/rok   | 200             | 200            | 4     |
| FULL    | 129 zł       | 1240 zł/rok  | 1000            | 1000           | 5     |

**Annual discount**: ~19–49% depending on plan (MINI has 49% off, others ~20%)
**Free trial**: 30 days with full features
**Pricing differentiator**: limits on number of codes (not features), separate limits for static and dynamic

## 6) API

- **No dedicated API mentioned** on the website
- Bulk generation (V-card, URL) is available via web interface, not programmatic API
- Focused on Polish SMB market rather than developer integrations

## 7) Login Methods

- **Standard email + password** account ("Moje konto" / My Account)
- No social login options visible
- Account creation required for dynamic QR codes, scan statistics, and management dashboard
- Free trial available without payment upfront
