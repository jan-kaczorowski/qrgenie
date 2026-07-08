require "stripe"

Rails.application.configure do
  config.stripe = {
    publishable_key: ENV["STRIPE_PUBLISHABLE_KEY"],
    secret_key: ENV["STRIPE_SECRET_KEY"],
    webhook_secret: ENV["STRIPE_WEBHOOK_SECRET"]
  }
end

# Set Stripe API key with fallback and validation
stripe_key = Rails.application.config.stripe[:secret_key]

if stripe_key.present?
  Stripe.api_key = stripe_key
  Rails.logger.info "Stripe API key configured successfully" if Rails.env.development?
else
  Rails.logger.warn "WARNING: Stripe API key not found in environment variables!"
end
