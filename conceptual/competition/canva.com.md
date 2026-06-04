# Canva QR Code Generator Analysis

**URL:** https://www.canva.com/qr-code-generator/

---

## 1) Main Page Look & Feel

- Page is behind Cloudflare protection (requires JS)
- Canva is a massive online design platform (not just a QR generator)
- QR code generator is one of many features within Canva's ecosystem
- Canva's overall design: polished, visual, drag-and-drop interface
- Freemium business model with Canva Pro and Canva Teams

## 2) Main Features

- **QR code generation as part of larger design tool** — not a standalone QR service
- **Drag-and-drop design** — create QR codes alongside other design elements
- **Templates** — thousands of design templates that can include QR codes
- **Brand kits** — consistent branding across designs including QR codes
- **Team collaboration** — share designs, comment, edit together
- **Magic Studio** — AI-powered design tools (Magic Write, Magic Design, etc.)
- **QR code customization**:
  - Colors matching brand palette
  - Logo integration
  - Part of larger poster/flyer/business card designs
- **Download** — PNG, JPG, PDF, SVG (with Canva Pro)

## 3) Supported QR Code Types

- **URL/Website** (primary use case in designs)
- Likely basic types only, since QR is a feature, not the product

## 4) General User Flow

- **Not a QR-first experience** — user comes to Canva for design
- Search for "QR Code" in Canva's template library
- Add QR code element to a design (poster, business card, flyer)
- Enter URL → QR code generates within the design canvas
- Customize colors to match brand
- Download final design (with QR code embedded)

## 5) Monetization Model

- **Freemium** — Canva Free (basic features, templates)
- **Canva Pro** (subscription) — premium features:
  - Background removal
  - Brand kits
  - Magic Studio AI tools
  - Premium templates
  - SVG downloads
- **Canva Teams** — collaboration features
- QR code generation is free, but premium export options require Pro

## 6) API

- **Canva Connect API** — developer platform for integrating Canva's design capabilities
- Canva Apps SDK — build apps that extend Canva's functionality
- QR code generation could be done programmatically via:
  - Canva's API (if they expose QR generation)
  - Third-party Canva apps

## 7) Login Methods

- **Email + password**
- **Google** OAuth
- **Apple** OAuth
- **Facebook** OAuth
- **Single sign-on** (SSO) for enterprise
- Canva account required — no anonymous QR generation
