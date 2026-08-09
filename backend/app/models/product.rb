class Product < ApplicationRecord
  PLAN_KEYS = %w[free pro business].freeze
  INTERVALS = %w[month year].freeze
  CURRENCIES = %w[PLN USD EUR].freeze

  validates :name, presence: true
  validates :plan_key, presence: true, inclusion: { in: PLAN_KEYS }
  validates :interval, presence: true, inclusion: { in: INTERVALS }
  validates :amount_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true, inclusion: { in: CURRENCIES }

  scope :active, -> { where(active: true) }
  scope :for_plan, ->(plan) { where(plan_key: plan) }

  has_many :orders, dependent: :destroy
  has_many :subscriptions, dependent: :destroy

  # Resolve a product by plan_key + billing interval.
  # Used by PaymentService when building a Checkout Session.
  #
  #   Product.for("pro", "month")  # => #<Product plan_key="pro" interval="month">
  def self.for(plan, interval)
    find_by(plan_key: plan, interval: interval)
  end

  # Build a Stripe Checkout line_items entry for this product.
  # Uses price_data (dynamic pricing) so no Stripe Price object needs to exist
  # beforehand.  All qrgenie subscriptions are recurring; interval comes
  # straight from the DB column ("month" / "year").
  #
  # Returns a hash ready to be passed inside line_items: [...] to
  # Stripe::Checkout::Session.create.
  def to_stripe_line_item
    {
      price_data: {
        currency: currency.downcase,  # Stripe expects lowercase: "pln"
        unit_amount: amount_cents,
        recurring: {
          interval: interval           # "month" or "year"
        },
        product_data: {
          name: name,
          description: description
        }
      },
      quantity: 1
    }
  end

  # Params for minting a standalone Stripe Price for this product.
  #
  # Subscription and Subscription Schedule *item* price_data only accept an
  # existing `product` id — NOT inline product_data (that shape is Checkout-only;
  # Stripe rejects it on schedule phases with "unknown parameter … product_data").
  # Stripe::Price.create, however, DOES accept product_data, so this is how we
  # mint a price for a schedule phase without storing Stripe Price IDs. The
  # metadata.product_id rides along so the created Price is traceable back to a
  # Product; PaymentService also stamps it on the phase item for the webhook.
  def to_stripe_price_params
    {
      currency: currency.downcase,
      unit_amount: amount_cents,
      recurring: { interval: interval },
      product_data: { name: name },
      metadata: { product_id: id }
    }
  end

  def amount_in_currency
    amount_cents / 100.0
  end
end
