class QrCode < ApplicationRecord
  belongs_to :user
  belongs_to :campaign, optional: true
  belongs_to :landing_page, optional: true
  has_many :scans, dependent: :destroy
  has_many :redirect_histories, dependent: :destroy

  QR_TYPES = %w[url pdf menu vcard wifi whatsapp event links payment text].freeze
  MODES = %w[static dynamic].freeze
  STATUSES = %w[active paused safe_mode].freeze

  validates :slug, presence: true, uniqueness: true
  validates :qr_type, inclusion: { in: QR_TYPES }
  validates :mode, inclusion: { in: MODES }
  validates :status, inclusion: { in: STATUSES }
  validates :name, presence: true

  before_validation :assign_slug, on: :create

  def short_url(host)
    "https://#{host}/r/#{slug}"
  end

  def encoded_value(host)
    if mode == "dynamic"
      short_url(host)
    else
      QrPayloadEncoder.encode(qr_type, content || {})
    end
  end

  def pause!
    update!(status: "paused")
  end

  def unpause!
    update!(status: "active")
  end

  private

  def assign_slug
    self.slug ||= loop do
      candidate = SecureRandom.base36(7)
      break candidate unless QrCode.exists?(slug: candidate)
    end
  end
end
