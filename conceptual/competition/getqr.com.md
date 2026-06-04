# GetQR.com Analysis

**URL:** https://www.getqr.com

---

## 1) Main Page Look & Feel

- Next.js application with client-side rendering
- Modern, premium design — clean, minimal, fast-loading
- Meta description: "Design dynamic QR codes with logos, frames, and colors. Track scans, edit content anytime, and download in JPG, PNG, or SVG"
- **30+ languages** supported via i18n (en, fr, de, it, es, ar, bg, zh, hr, cs, da, nl, et, fi, el, hu, ja, ko, lv, lt, no, pl, pt, ro, ru, sk, sl, sv, tr, uk)
- Built with shadcn/ui components and Recharts for analytics
- Social proof in header: "🏆 #1 QR Code Generator"
- Trust metrics: "1,151,456 users" and "33,259,893 scans" with animated counters
- Created by the same team behind **dub.co** (link management platform) — indicated by twitter:creator metadata
- Google Tag Manager for analytics

## 2) Main Features

- **Dynamic QR codes** — fully editable after printing
- **Analytics dashboard** — track scans, unique clicks with Recharts visualizations
  - Total scans and unique scans (e.g., "2.4K Total Scans, 1.8K Unique Scans" in last 7 days)
  - Animated area charts for scan data
- **Design customization**:
  - Logo upload
  - Colors and frames
  - Multiple download formats (JPG, PNG, SVG)
- **Bulk creation** likely available
- **Mobile-responsive** — separate mobile analytics view ("mobile_my_qrs" images)
- **Progressive Web App** — manifest at `/manifest.webmanifest`
- **Editable even after printing** — key value proposition prominently displayed

## 3) Supported QR Code Types

Based on the app structure and analytics code:
- **Website/URL** (primary)
- **PDF**
- **Image** gallery
- **Video**
- **Text**
- Likely also:
  - vCard
  - WiFi
  - WhatsApp
  - SMS
  - Email
  - Social Media
  - App stores

## 4) General User Flow

1. **Landing page** → strong hero with "Create QR Code" CTA, trust metrics
2. **QR creation flow** → select type, enter content, customize design
3. **Download** QR code
4. **Dashboard** ("My QRs") → manage all created codes
5. **Analytics** → track scans with charts, filter by time period (last 7 days)
6. **Edit** → change dynamic QR code content anytime without reprinting

## 5) Monetization Model

- **Freemium** based on the analytics tracking and "Create QR Code" CTA
- Pricing page at `/pricing` returned 404, suggesting pricing is behind login or restructured
- Likely **subscription-based** for premium features:
  - Dynamic QR codes
  - Analytics and tracking
  - Bulk operations
  - Higher download resolution
- **dub.co integration** — GetQR is likely part of the Dub ecosystem, cross-selling link management + QR codes

## 6) API

- **No explicit API documentation** visible on the public site
- Given the Dub.co connection (link management API), there might be:
  - Programmatic QR code generation via Dub.co's API
  - Webhook integrations for scan events
  - Developer-friendly approach possible

## 7) Login Methods

- **Login** button in header
- **Create QR Code** likely triggers sign-up flow
- Given the modern stack (Next.js), typical providers:
  - Email + password
  - Google OAuth
  - GitHub (common in developer-focused platforms)
- From Dub.co connection: likely **social login** options
- Account required for managing dynamic codes and viewing analytics
