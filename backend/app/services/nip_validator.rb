# frozen_string_literal: true

# NipValidator
# ============
# Validates Polish Tax Identification Numbers (Numer Identyfikacji Podatkowej).
#
# A NIP is exactly 10 digits.  The 10th digit is a weighted checksum:
#   weights = [6, 5, 7, 2, 3, 4, 5, 6, 7]
#   checksum = (sum of digit[i] * weight[i] for i in 0..8) mod 11
#   valid if checksum == digit[9]  AND checksum != 10
#
# Usage:
#   NipValidator.valid?("5261040828")  # => true
#   NipValidator.valid?("526-104-08-28")  # => true  (dashes/spaces stripped)
#   NipValidator.valid?("0000000000")  # => false
class NipValidator
  WEIGHTS = [6, 5, 7, 2, 3, 4, 5, 6, 7].freeze
  private_constant :WEIGHTS

  # Returns true if +nip+ is a structurally valid Polish NIP.
  # Strips non-digit characters before checking so hyphenated forms
  # ("526-104-08-28") are accepted.
  def self.valid?(nip)
    return false if nip.blank?

    digits = nip.to_s.gsub(/\D/, "")
    return false unless digits.length == 10

    # NIPs cannot start with 0 (no Polish tax subject has a leading-zero NIP).
    return false if digits[0] == "0"

    digit_ints = digits.chars.map(&:to_i)
    checksum   = WEIGHTS.each_with_index.sum { |w, i| w * digit_ints[i] } % 11

    # checksum == 10 is mathematically impossible for a correct NIP but guard it
    # explicitly per the spec.
    checksum != 10 && checksum == digit_ints[9]
  end
end
