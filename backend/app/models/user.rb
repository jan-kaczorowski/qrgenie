class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher
  include PlanEntitlements

  devise :database_authenticatable, :registerable,
         :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  has_many :qr_codes, dependent: :destroy
  has_many :campaigns, dependent: :destroy
  has_many :landing_pages, dependent: :destroy
  has_many :orders, dependent: :destroy
  has_many :subscriptions, dependent: :destroy
  has_many :payment_accounts, dependent: :destroy

  validates :name, presence: true
  validates :plan, inclusion: { in: %w[free pro business] }

  after_create :set_jti

  private

  def set_jti
    update_column(:jti, SecureRandom.uuid) if jti.blank?
  end
end
