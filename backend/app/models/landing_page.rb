class LandingPage < ApplicationRecord
  belongs_to :user
  has_many :qr_codes, dependent: :nullify
  has_many :scans, through: :qr_codes

  has_one_attached :file

  TEMPLATES = %w[menu vcard pdf event payment].freeze

  validates :slug, presence: true, uniqueness: true
  validates :template, inclusion: { in: TEMPLATES }

  before_validation :assign_slug, on: :create

  private

  def assign_slug
    self.slug ||= loop do
      candidate = SecureRandom.base36(7)
      break candidate unless LandingPage.exists?(slug: candidate)
    end
  end
end
