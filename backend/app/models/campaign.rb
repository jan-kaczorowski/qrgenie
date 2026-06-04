class Campaign < ApplicationRecord
  belongs_to :user
  has_many :qr_codes, dependent: :nullify

  validates :name, presence: true

  def qr_codes_count
    qr_codes.count
  end

  def scan_count
    Scan.joins(:qr_code).where(qr_codes: { campaign_id: id }).count
  end
end
