class Order < ApplicationRecord
  ORDER_TYPES = %w[one_time top_up subscription].freeze
  STATUSES = %w[pending succeeded failed refunded].freeze

  belongs_to :user
  belongs_to :product

  validates :order_type, presence: true, inclusion: { in: ORDER_TYPES }
  validates :amount_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :currency, presence: true

  scope :succeeded, -> { where(status: "succeeded") }
  scope :pending, -> { where(status: "pending") }

  def amount_in_currency
    amount_cents / 100.0
  end
end
