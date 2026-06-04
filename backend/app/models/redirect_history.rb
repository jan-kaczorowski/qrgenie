class RedirectHistory < ApplicationRecord
  belongs_to :qr_code

  validates :from_value, presence: true
  validates :to_value, presence: true
end
