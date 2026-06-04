class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher

  devise :database_authenticatable, :registerable,
         :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  has_many :qr_codes, dependent: :destroy
  has_many :campaigns, dependent: :destroy
  has_many :landing_pages, dependent: :destroy

  validates :name, presence: true
  validates :plan, inclusion: { in: %w[free starter business agency] }

  after_create :set_jti

  private

  def set_jti
    update_column(:jti, SecureRandom.uuid) if jti.blank?
  end
end
