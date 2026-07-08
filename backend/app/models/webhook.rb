class Webhook < ApplicationRecord
  STATUSES = %w[pending processing processed failed].freeze
  PROVIDERS = %w[stripe].freeze

  validates :provider, presence: true, inclusion: { in: PROVIDERS }
  validates :event_type, presence: true
  validates :payload, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :stripe_event_id, uniqueness: true, allow_nil: true

  scope :pending, -> { where(status: "pending") }
  scope :processed, -> { where(status: "processed") }
  scope :failed, -> { where(status: "failed") }
  scope :recent, -> { order(created_at: :desc) }

  def parsed_payload
    @parsed_payload ||= JSON.parse(payload)
  rescue JSON::ParserError
    {}
  end
end
