# QRFY.com Analysis

**URL:** https://www.qrfy.com

---

## 1) Main Page Look & Feel

- Fully client-rendered React SPA (single-page application)
- Modern, clean design with blue (#1D59F9) primary color
- Lato + Inter font family
- Fast initial load with preloaded fonts and inline CSS
- Meta title: "QR Code Generator: Create your Free QR code"
- Multilingual support (from i18n structure in the codebase)
- OG description: "QR Code Generator for Websites, Video, PDF and more. Customize with logo, colors, and frames. Download in high-res."

## 2) Main Features

Based on extracted JS bundle analysis:

- **QR Code Builder** (`/app/builder`) — create QR codes with customization
- **Bulk QR Generator** (`/app/bulk-qr-code-generator`) — mass creation
- **Dashboard** (`/app/my-qr-codes`) — manage all QR codes
- **Folder organization** (`/app/my-qr-codes/folder/:id`) — organize by folders
- **Analysis** (`/app/analysis`) — scan statistics and insights
- **Templates** (`/app/templates`) — pre-designed QR code templates
- **Custom domains** (`/app/my-domains`) — branded QR domains
- **Team management** (`/app/users`) — multi-user accounts
- **Referral program** (`/app/referrals`)
- **Security history** (`/app/security-history`)
- **Account management** (`/app/my-account`)
- **Plans & payments** (`/app/plans-and-payments`)
- **Push notifications** support
- **2-factor authentication** support
- **Checkout** system (`/app/checkout`)
- **Mockup generator** (`/mockup/:type`)
- **GDPR compliance** page
- **About us** page with mission/values/achievements
- **Performance stats tracked**: achievements mention "codes created to date", "scans", "Trustpilot Reviews (4.6)", "Google Reviews (4.7)"

**Social proof:** Achievements section shows QR codes created, total scans, Trustpilot rating, Google rating.

## 3) Supported QR Code Types

Based on the route structure and builder logic, QRFY likely supports all standard types:
- URL/Website
- vCard (digital business card)
- WiFi
- WhatsApp
- SMS
- Text
- PDF
- Image gallery
- Video
- Social Media
- Event
- App stores
- Email
- Phone call
- Menu/restaurant
- Coupon
- And possibly more (templates suggest many use cases)

## 4) General User Flow

1. **Landing page** → hero section with CTA to create QR codes
2. **Builder** (`/app/builder`) → select QR type, enter content, customize design
3. **Preview** QR code in real-time
4. **Download** → sign-up may be required for download
5. **Dashboard** → manage all created QR codes, view stats
6. **Analysis** → track scans, locations, devices

App has an account modal system:
- `OPEN_ACCOUNT_MODAL` / `CLOSE_ACCOUNT_MODAL` — modal-based sign-up
- `SET_TRIAL_QR_LIMIT_REACHED_OPEN` — limits free usage with trial
- `SET_SUBSCRIBE_MODAL_OPEN` — subscription upsell after limits

## 5) Monetization Model

- **Freemium with trial limits** — free tier with limits on QR codes
- **Subscription plans** — Route `/pricing` exists (full pricing page)
- **Billing info** management and currency selection
- Different pricing tiers based on features
- Payment method stored per user
- Referral program (viral growth mechanism)
- "Trial QR limit reached" modal — converts free users to paid

## 6) API

- **Yes, has API** — from codebase: `SET_HAS_API_KEY` action
- API documentation route: `/docs/:tag?/:method?`
- API keys managed from user account dashboard

## 7) Login Methods

- **Email + password** registration/login
- **Social login providers** (from i18n: "Continue with {provider}", "Download with {provider}")
  - Likely Google, Facebook, Apple (standard OAuth providers)
- **Forgotten password** recovery flow with email reset
- **2-factor authentication** via authenticator app
- **Registration modal** appears when trying to download QR codes
- Account types: standard user + collaborator (team) with "activation pending" state
