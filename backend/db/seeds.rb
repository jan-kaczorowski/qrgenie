# frozen_string_literal: true
BRAND_NAME   = Rails.application.config.x.brand_name
BRAND_DOMAIN = Rails.application.config.x.brand_domain

# Payment currency follows the instance locale (pl → PLN, otherwise EUR).
SEED_LOCALE   = I18n.default_locale.to_s
SEED_CURRENCY = SEED_LOCALE == "pl" ? "PLN" : "EUR"

# Idempotent seed: demo@<brand_domain> / password123
puts "Seeding demo data..."

# ── Products (Stripe-billable plans) ──────────────────────────────────────
# Free is not a Stripe product — no seed required.
# Annual price ≈ 12 × monthly × 0.80 (20% discount, as advertised in plans.ts).
product_defs = [
  {
    plan_key: "pro",
    interval: "month",
    name: "Pro (Monthly)",
    description: "For freelancers and small businesses. 25 dynamic codes, full analytics, SVG/EPS export, API access (1,000 req/mo).",
    amount_cents: 2_900,  # 29 zł
    currency: "PLN"
  },
  {
    plan_key: "pro",
    interval: "year",
    name: "Pro (Annual)",
    description: "Pro plan billed annually — 20% off vs monthly.",
    amount_cents: 27_840, # 29 × 12 × 0.80 = 278.40 zł → 27 840 gr
    currency: "PLN"
  },
  {
    plan_key: "business",
    interval: "month",
    name: "Business (Monthly)",
    description: "For agencies and larger SMBs. Unlimited dynamic codes, bulk CSV (500/batch), API access (10,000 req/mo), custom domain redirect.",
    amount_cents: 7_900,  # 79 zł
    currency: "PLN"
  },
  {
    plan_key: "business",
    interval: "year",
    name: "Business (Annual)",
    description: "Business plan billed annually — 20% off vs monthly.",
    amount_cents: 75_840, # 79 × 12 × 0.80 = 758.40 zł → 75 840 gr
    currency: "PLN"
  }
]

product_defs.each do |attrs|
  p = Product.find_or_initialize_by(plan_key: attrs[:plan_key], interval: attrs[:interval])
  p.assign_attributes(attrs)
  p.active = true
  p.save!
end
puts "  Products: #{Product.count} records (pro+business × month+year)"

# ── Demo User ─────────────────────────────────────────────────────────────
user = User.find_or_initialize_by(email: "demo@#{BRAND_DOMAIN}")
user.assign_attributes(
  name: "Demo Studio",
  plan: "business",
  password: "password123",
  password_confirmation: "password123"
)
user.save!(validate: false) unless user.persisted?
user.update_columns(jti: SecureRandom.uuid) if user.jti.blank?
puts "  User: #{user.email}"

# ── Campaigns ─────────────────────────────────────────────────────────────
campaigns_data = [
  { name: "Spring Menu 2025", color: "#01B5B1" },
  { name: "Business Cards", color: "#0176E4" },
  { name: "Event Posters", color: "#00D292" }
]

campaigns = campaigns_data.map do |attrs|
  c = user.campaigns.find_or_initialize_by(name: attrs[:name])
  c.color = attrs[:color]
  c.save!
  c
end
puts "  Campaigns: #{campaigns.map(&:name).join(", ")}"

# ── Landing Pages ─────────────────────────────────────────────────────────
lp_menu = user.landing_pages.find_or_initialize_by(template: "menu")
lp_menu.assign_attributes(
  title: "Café Lumière — Menu",
  published: true,
  data: {
    restaurant: "Café Lumière",
    hours: "Mon–Fri 8:00–22:00",
    address: "ul. Nowy Świat 12, Warsaw",
    phone: "+48 22 100 200 3",
    instagram: "@cafelumiere",
    sections: [
      {
        name: "Breakfast",
        items: [
          { name: "Avocado Toast", desc: "Sourdough, poached egg, cherry tomatoes", price: "24 PLN" },
          { name: "Granola Bowl", desc: "Greek yogurt, seasonal berries, honey", price: "18 PLN" }
        ]
      },
      {
        name: "Mains",
        items: [
          { name: "Grilled Salmon", desc: "With lemon butter sauce and roasted veg", price: "48 PLN" },
          { name: "Pasta Arrabiata", desc: "Spicy tomato, garlic, basil, parmesan", price: "32 PLN" }
        ]
      }
    ]
  }
)
lp_menu.save!

lp_vcard = user.landing_pages.find_or_initialize_by(template: "vcard")
lp_vcard.assign_attributes(
  title: "Marta Kowalska — Business Card",
  published: true,
  data: {
    name: "Marta Kowalska",
    role: "Founder",
    company: "Northbridge Studio",
    phone: "+48 600 120 340",
    email: "marta@northbridge.co",
    website: "https://northbridge.co",
    address: "ul. Mokotowska 15, Warsaw"
  }
)
lp_vcard.save!

lp_payment = user.landing_pages.find_or_initialize_by(template: "payment")
lp_payment.assign_attributes(
  title: "Invoice Payment",
  published: true,
  language: SEED_LOCALE,
  data: {
    payee: "Northbridge Studio",
    iban: "PL61109010140000071219814321",
    amount: "128.00",
    currency: SEED_CURRENCY,
    reference: "INV-0418"
  }
)
lp_payment.save!

puts "  Landing Pages: menu, vcard, payment"

# ── QR Codes ──────────────────────────────────────────────────────────────
qr_defs = [
  {
    name: "Café Lumière Menu",
    qr_type: "menu",
    mode: "dynamic",
    destination: "https://cafelumiere.pl/menu",
    landing_page_obj: lp_menu,
    campaign_obj: campaigns[0],
    content: { restaurant: "Café Lumière", url: "https://cafelumiere.pl/menu" },
    design: { fg: "gradient", style: "rounded", frame_label: "SCAN THE MENU", logo: true }
  },
  {
    name: "Spring Specials PDF",
    qr_type: "pdf",
    mode: "dynamic",
    destination: "https://cafelumiere.pl/spring-specials.pdf",
    campaign_obj: campaigns[0],
    content: { title: "Spring Specials", file_url: "https://cafelumiere.pl/spring-specials.pdf" },
    design: { fg: "#0176E4", style: "square", frame_label: "DOWNLOAD PDF" }
  },
  {
    name: "Marta Business Card",
    qr_type: "vcard",
    mode: "dynamic",
    destination: nil,
    landing_page_obj: lp_vcard,
    campaign_obj: campaigns[1],
    content: { name: "Marta Kowalska", role: "Founder", company: "Northbridge Studio",
                phone: "+48 600 120 340", email: "marta@northbridge.co",
                website: "https://northbridge.co" },
    design: { fg: "gradient", style: "dots", frame_label: "SAVE CONTACT", logo: true }
  },
  {
    name: "Office WiFi",
    qr_type: "wifi",
    mode: "static",
    destination: nil,
    campaign_obj: campaigns[1],
    content: { ssid: "Northbridge-Office", password: "northbridge2025", security: "WPA2" },
    design: { fg: "#00A471", style: "rounded" }
  },
  {
    name: "WhatsApp Contact",
    qr_type: "whatsapp",
    mode: "static",
    destination: nil,
    content: { phone: "+48600120340", message: "Hi! I scanned your QR code." },
    design: { fg: "#025D38", style: "square" }
  },
  {
    name: "Spring Launch Event",
    qr_type: "event",
    mode: "dynamic",
    destination: "https://#{BRAND_DOMAIN}/rsvp",
    campaign_obj: campaigns[2],
    content: { title: "Spring Launch Night", starts_at: "2025-06-14 19:00",
                location: "Northbridge Studio, Warsaw",
                registration_url: "https://#{BRAND_DOMAIN}/rsvp" },
    design: { fg: "gradient", style: "rounded", frame_label: "RSVP NOW" }
  },
  {
    name: "Invoice QR Payment",
    qr_type: "payment",
    mode: "static",
    destination: nil,
    content: { payee: "Northbridge Studio", iban: "PL61109010140000071219814321",
                amount: "128.00", currency: SEED_CURRENCY, reference: "INV-0418" },
    design: { fg: "#0176E4", style: "square", frame_label: "PAY NOW" }
  }
]

qr_codes = qr_defs.map do |attrs|
  lp = attrs.delete(:landing_page_obj)
  camp = attrs.delete(:campaign_obj)

  qr = user.qr_codes.find_or_initialize_by(name: attrs[:name])
  qr.assign_attributes(attrs.merge(status: qr.status.presence || "active", scan_count: qr.scan_count || 0))
  qr.landing_page = lp if lp
  qr.campaign = camp if camp
  qr.save!
  qr
end
puts "  QR Codes: #{qr_codes.map(&:name).join(", ")}"

# ── Scans (600 spread over last 14 days) ─────────────────────────────────
if Scan.count < 100
  puts "  Seeding ~600 scans..."

  countries = [
    *Array.new(40, "Poland"),
    *Array.new(24, "Germany"),
    *Array.new(15, "United Kingdom"),
    *Array.new(8, "France"),
    *Array.new(5, "Netherlands"),
    *Array.new(4, "Ukraine"),
    *Array.new(4, "Other")
  ]

  device_mix = [
    *Array.new(73, "mobile"),
    *Array.new(20, "tablet"),
    *Array.new(7, "desktop")
  ]

  os_by_device = {
    "mobile"  => ["iOS", "Android"],
    "tablet"  => ["iOS", "Android"],
    "desktop" => ["Windows", "macOS", "Linux"]
  }

  dynamic_codes = qr_codes.select { |q| q.mode == "dynamic" }

  600.times do
    qr = dynamic_codes.sample
    scanned_at = rand(14 * 24 * 3600).seconds.ago
    device_type = device_mix.sample
    os = os_by_device[device_type].sample
    country = countries.sample

    Scan.create!(
      qr_code: qr,
      scanned_at: scanned_at,
      device_type: device_type,
      os: os,
      country: country,
      city: (country == "Poland" ? ["Warsaw", "Kraków", "Gdańsk", "Wrocław"].sample : nil),
      referrer: nil
    )
  end

  # Update scan_count caches
  dynamic_codes.each do |qr|
    count = qr.scans.count
    last = qr.scans.maximum(:scanned_at)
    qr.update_columns(scan_count: count, last_scan_at: last)
  end
  puts "  Created #{Scan.count} scans"
else
  puts "  Skipping scans (#{Scan.count} already exist)"
end

puts "Seed complete."
