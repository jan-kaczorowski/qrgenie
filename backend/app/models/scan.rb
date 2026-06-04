class Scan < ApplicationRecord
  belongs_to :qr_code

  DEVICE_TYPES = %w[mobile tablet desktop].freeze

  validates :device_type, inclusion: { in: DEVICE_TYPES }, allow_nil: true
end
