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

  def amount_in_currency
    amount_cents / 100.0
  end
end
