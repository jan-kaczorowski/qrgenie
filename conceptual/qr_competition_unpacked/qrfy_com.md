# QRFY analysis

> Research note: analysis based on publicly accessible pages inspected on 2026-05-31. Some pages are JavaScript-heavy; where a page exposed limited crawlable text, conclusions are marked as "not visible from public crawl" rather than guessed.


Sources:
- https://qrfy.com/
- https://qrfy.com/pricing
- https://qrfy.com/qr-types
- https://qrfy.com/docs/QR/bulk-create
- https://qrfy.com/login

## 1) Main page look & positioning

QRFY appears to be a polished SaaS QR generator focused on branded, editable, trackable QR codes. The crawlable home page text was limited, but search snippets and public pages describe the main promise as: create branded QR codes quickly, track scans live, and update destination URLs even after printing.

The positioning is business/marketing-oriented rather than a lightweight utility.

## 2) Main features

Visible/publicly indexed features include:

- Branded QR codes.
- Dynamic/editable destination URLs.
- Live scan tracking.
- Static and dynamic QR generation.
- Analytics.
- Bulk creation/download.
- Custom domain.
- Google and Facebook pixel integration.
- Unlimited users on paid plans.
- REST/API-based generation.
- Multiple download formats.

## 3) Supported QR code types

The specific `qr-types` page was not crawlable in detail, but public snippets and type pages refer to a wide set including:

- URL/static URL
- PDF
- Menu
- Coupon
- Likely common business QR types such as vCard, social, apps, etc.

Because the crawlable page did not expose the full type list, treat this as incomplete.

## 4) General flow

Likely flow based on public pages:

1. Sign up or start QR creation.
2. Select QR code type.
3. Enter destination/content.
4. Customize branding/design.
5. Download/share.
6. Manage, edit, and track scans from dashboard.

For bulk/API use, QRFY also supports creating QR codes from CSV/XLSX or REST API.

## 5) Perceived monetization model

Subscription SaaS with free trial.

Public pricing snippets show a 7-day free trial and paid plans. A third-party crawl of QRFY pricing reported plans such as quarterly, semi-annual, and annual subscriptions, with features like unlimited scans, analytics, custom domain, bulk creation, and API integration.

The core paid value is not QR image generation itself; it is dynamic editability, analytics, scale, and campaign management.

## 6) API

Yes. QRFY has a public API documentation page for bulk creation. Public snippets describe REST API and bulk generation for static and dynamic QR codes.

## 7) Login methods

The login page exists. The crawlable content did not expose all authentication providers, so the safe conclusion is:

- Email/password login is very likely.
- Social login availability was not visible from crawlable content.
