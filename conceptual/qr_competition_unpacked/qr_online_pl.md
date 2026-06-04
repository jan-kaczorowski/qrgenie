# QR-Online.pl analysis

> Research note: analysis based on publicly accessible pages inspected on 2026-05-31. Some pages are JavaScript-heavy; where a page exposed limited crawlable text, conclusions are marked as "not visible from public crawl" rather than guessed.


Sources:
- https://qr-online.pl/
- https://www.qr-online.pl/generuj/transfer

## 1) Main page look & positioning

QR-Online.pl is a Polish-language site with a more traditional, informational, utility-oriented feel. It combines an educational portal, a free QR generator, account-based advanced features, and links to related specialized services.

The homepage headline is about creating professional QR codes and managing QR codes to increase digital presence. It prominently links to **Generator kodów**, **Odczytaj kod**, educational pages about QR codes, FAQ, blog, contact, and **Moje konto**.

The design impression is less “SaaS startup landing page” and more “local Polish utility/service provider with a generator and support services.”

## 2) Main features

Visible features:

- Free QR generator without login for basic static codes.
- QR code reader.
- Account panel for managing codes.
- Saving generated static codes.
- Dynamic QR codes.
- Editing dynamic QR destinations without changing the printed QR.
- Dynamic QR scan statistics.
- Approximate scanner location.
- Styling options: logo, color, shape customization.
- Error correction level selection.
- Polish payment-transfer QR code generation.
- Related check-in/event attendance product and dynamic QR product.

## 3) Supported QR code types

Visible generator types:

- Adres www / URL
- Tekstowy / text
- Wizytówka VCARD
- E-mail
- SMS
- Przelew bankowy / bank transfer
- Kod dynamiczny / dynamic code

Homepage also highlights URL, e-wizytówka, bank transfer, and “other” types.

## 4) General flow

Basic static flow:

1. Choose generator type.
2. Fill fields.
3. Optionally configure error correction.
4. Optionally add logo/color if available.
5. Generate and download.

Advanced flow:

1. Create account.
2. Use customer panel.
3. Save/manage codes.
4. Create dynamic codes.
5. Edit target URLs and view statistics.

The product explicitly says basic no-login generation is free and paid functions cannot be used accidentally.

## 5) Perceived monetization model

Freemium with paid account subscription:

- Basic generator is free, including commercial use.
- Extended account features require registration/login.
- Full use of extended features requires buying a subscription.
- Public text mentions a 30-day free trial and packages from **80 PLN/year**.

This is the clearest low-price/localized offer among the inspected competitors.

## 6) API

No obvious public API was visible in the inspected pages. The company says it builds web/mobile applications and integrations, so custom development may be possible, but a self-serve public QR API was not apparent.

## 7) Login methods

Visible login/account path:

- **Moje konto**
- **Załóż konto**

Social login methods were not visible in the inspected public text.
