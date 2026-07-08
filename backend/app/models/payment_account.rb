class PaymentAccount < ApplicationRecord
  PROVIDERS = %w[stripe].freeze

  belongs_to :user

  validates :provider, presence: true, inclusion: { in: PROVIDERS }
  validates :provider, uniqueness: { scope: :user_id }

  scope :active, -> { where(active: true) }
  scope :for_provider, ->(provider) { where(provider: provider) }

  def stripe_customer_id
    provider == "stripe" ? external_customer_id : nil
  end
end
