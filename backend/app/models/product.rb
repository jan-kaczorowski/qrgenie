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

  # Build a Stripe Subscription Schedule phase item for this product.
  #
  # Mirrors #to_stripe_line_item (inline price_data — this app stores no Stripe
  # Price IDs) but is shaped for subscription_schedules phases[].items[]:
  #   - price_data.recurring.interval drives the phase cadence,
  #   - metadata.product_id lets PaymentEventHandler resolve the phase back to a
  #     Product → plan_key when Stripe emits customer.subscription.updated with
  #     the schedule attached.
  #
  # [VERIFY against live Stripe] Subscription Schedule phase items accept inline
  # price_data with product_data (per the inline-price docs); confirm in the
  # Stripe sandbox that product_data is honoured here as it is for Checkout.
  def to_stripe_schedule_phase_item
    {
      price_data: {
        currency: currency.downcase,
        unit_amount: amount_cents,
        recurring: { interval: interval },
        product_data: { name: name }
      },
      quantity: 1,
      metadata: { product_id: id }
    }
  end

  def amount_in_currency
    amount_cents / 100.0
  end
end
