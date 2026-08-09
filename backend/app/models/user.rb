class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher
  include PlanEntitlements

  devise :database_authenticatable, :registerable,
         :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  has_many :identities, dependent: :destroy
  has_many :qr_codes, dependent: :destroy
  has_many :campaigns, dependent: :destroy
  has_many :landing_pages, dependent: :destroy
  has_many :orders, dependent: :destroy
  has_many :subscriptions, dependent: :destroy
  has_many :payment_accounts, dependent: :destroy
  has_many :user_logs, dependent: :destroy

  BUYER_TYPES = %w[person company].freeze

  validates :name, presence: true
  validates :plan, inclusion: { in: %w[free pro business] }
  validates :buyer_type, inclusion: { in: BUYER_TYPES }

  # Returns true when the user has supplied enough billing information to
  # issue a wFirma invoice.
  #
  # Everyone requires a postal address (street, city, zip, countrycode).
  # Company buyers additionally require company_name and a VAT/tax ID:
  #   - PL companies: NipValidator checksum (structural only — VIES not called here).
  #   - Non-PL companies: nip/vat-id must be present; no PL checksum applied.
  # VIES validity is never required here — a VIES failure only affects VAT
  # treatment (fallback to 23%), it never blocks checkout.
  def has_complete_billing?
    return false if street.blank? || city.blank? || zip.blank? || countrycode.blank?

    if buyer_type == "company"
      return false unless company_name.present? && nip.present?

      countrycode.upcase == "PL" ? NipValidator.valid?(nip) : true
    else
      true
    end
  end

  after_create :set_jti

  private

  def set_jti
    update_column(:jti, SecureRandom.uuid) if jti.blank?
  end
end
