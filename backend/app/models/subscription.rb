class Subscription < ApplicationRecord
  # Full set of statuses Stripe can send on a Subscription object.
  # Reference: https://stripe.com/docs/api/subscriptions/object#subscription_object-status
  # Keeping an explicit list (rather than removing the validation) so unexpected
  # values surface as a model error rather than silently polluting the column;
  # expand here whenever Stripe adds a new status.
  STATUSES = %w[
    active
    canceled
    incomplete
    incomplete_expired
    past_due
    paused
    trialing
    unpaid
  ].freeze

  belongs_to :user
  belongs_to :product, optional: true

  validates :external_id, presence: true, uniqueness: true
  validates :status, presence: true, inclusion: { in: STATUSES }

  scope :active, -> { where(status: %w[active trialing]) }

  def active?
    %w[active trialing].include?(status)
  end

  def canceled?
    status == "canceled"
  end

  # True when a scheduled change to a DIFFERENT paid plan (taking effect at the
  # end of the current period, via a Stripe Subscription Schedule) is tracked.
  def pending_downgrade?
    pending_plan_key.present?
  end
end
