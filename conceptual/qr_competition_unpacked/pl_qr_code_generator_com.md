# pl.qr-code-generator.com analysis

> Research note: analysis based on publicly accessible pages inspected on 2026-05-31. Some pages are JavaScript-heavy; where a page exposed limited crawlable text, conclusions are marked as "not visible from public crawl" rather than guessed.


Sources:
- https://pl.qr-code-generator.com/
- https://pl.qr-code-generator.com/ceny/
- https://pl.qr-code-generator.com/qr-code-api/
- https://login.qr-code-generator.com/

## 1) Main page look & positioning

This is QR Code Generator by Bitly, localized into Polish. It is one of the most mature and enterprise-looking competitors. The home page is strongly marketing-oriented and built around QR campaign use cases, not just generation.

The site emphasizes examples of where QR codes can be used: business cards, flyers, brochures, packaging, banners, books, clothing, displays, tickets, vehicles, websites, windows, giveaways, and more.

The page is also more trust/compliance-heavy than most smaller competitors: public pricing pages show GDPR, CCPA, and SOC 2 Type 2 badges.

## 2) Main features

Visible features:

- QR code creation across a wide range of functions.
- Dynamic QR codes.
- Scan analytics: time, place, device, total scans.
- Download raw statistics as PDF/CSV.
- Custom colors, shapes, logos, templates.
- High-quality print formats: JPEG, PNG, EPS, SVG.
- Account sharing/team users.
- Bulk creation via CSV.
- QR Code API.
- Enterprise options: white labeling, more QR codes, API, add-ons.
- Help center and educational resources.
- Printing-shop integration.

## 3) Supported QR code types

The public home text gives examples rather than one clean visible type list. It mentions:

- Website / URL
- Facebook like / social functions
- PDF price list
- Video
- Image gallery
- Contact data
- Business-card uses
- Static URL, dynamic URL, vCard, and plain text in bulk creation/API contexts

From the API frame icons and product examples, supported families include app, business, coupon, event, Facebook, feedback, gallery, mobile, MP3, PDF, rating, social, URL, vCard, and video.

## 4) General flow

Publicly described flow:

1. Choose the QR code function.
2. Enter content.
3. Customize colors/logo/design.
4. Download in print-quality formats.
5. Manage campaigns and statistics in account/dashboard.

The site also communicates a 14-day free trial for PRO features.

## 5) Perceived monetization model

Professional SaaS subscription with enterprise upsell.

Public pricing on the Polish page:

- 14-day free trial.
- Starter: shown as annual/monthly pricing with 2 dynamic QR codes, 10,000 scans, 1 user.
- Advanced: annual plan, 50 dynamic QR codes, unlimited scans, bulk creation, API requests, 2 users.
- Professional: 250 dynamic QR codes, unlimited scans, larger bulk/API limits, 5 users, premium support.
- Enterprise: custom plan for more QR codes, white labeling, API, and add-ons.

The product monetizes marketing-grade dynamic QR usage, teams, analytics, bulk/API, and enterprise controls.

## 6) API

Yes. There is a QR Code API for static codes.

Visible API details:

- Endpoint: `https://api.qr-code-generator.com/v1/create?access-token=...`
- Methods: GET and POST.
- Response: binary image file.
- Formats: JPG, PNG, SVG, EPS.
- Supports colors, markers, frames, logos, frame icons, and frame text.
- Access token available from Account > API.
- Public page suggests contacting the company for individual/large-scale use over 500 requests/day.

Important limitation: the publicly described API is focused on generating **static** QR images, not necessarily full dynamic campaign objects.

## 7) Login methods

Visible login methods:

- Work email + password.
- Google Account login.
- “Keep me signed in.”
- Forgot password.
