# Idempotent seeding of the Stripe-billable plan Products (pro/business × month/year).
#
# Shared source of truth loaded by BOTH db/seeds.rb and the `products:seed` rake task
# (which the container entrypoint runs on every boot). Unlike the full db/seeds.rb, this
# creates NO demo user or demo content, so it is safe to run in production.
#
# Free is not a Stripe product — no row needed. Annual ≈ 12 × monthly × 0.80 (20% off,
# matching the pricing advertised in the frontend plans).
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
  product = Product.find_or_initialize_by(plan_key: attrs[:plan_key], interval: attrs[:interval])
  product.assign_attributes(attrs)
  product.active = true
  product.save!
end

puts "  Products: #{Product.count} records (pro+business × month+year)"
