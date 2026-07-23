namespace :products do
  desc "Idempotently seed the Stripe-billable plan Products (pro/business × month/year). " \
       "Safe in production — creates no demo data. Run on every deploy via the entrypoint."
  task seed: :environment do
    load Rails.root.join("db/seeds/products.rb")
  end
end
