# frozen_string_literal: true

# VatTreatment
# ============
# Resolves the VAT treatment for an invoice based on the billing snapshot
# captured at order creation time.
#
# Policy (per wfirma_integration.md, section "VAT treatment by buyer
# jurisdiction"):
#
#   PL company (countrycode == "PL")
#     → :pl_standard — 23% PL VAT, buyer NIP on invoice
#
#   EU company (countrycode in EU_COUNTRY_CODES, != "PL") with a VIES-valid
#   VAT-UE number
#     → :eu_reverse_charge — no PL VAT, "reverse charge" annotation,
#        wFirma vat_code "np" (outside-PL supply, buyer self-accounts)
#
#   EU company whose VAT-UE number fails VIES (or VIES unreachable)
#     → :pl_standard — conservative fallback (23% PL VAT).  Taxable-person
#        status cannot be substantiated per Implementing Reg. 282/2011 art. 18,
#        so we treat the sale as domestic rather than apply reverse charge on an
#        unverifiable number.  Record the VIES result on the order for audit.
#
#   Non-EU company (countrycode not in EU_COUNTRY_CODES)
#     → :export_outside_scope — export of services, outside the scope of PL VAT
#        (art. 28b place-of-supply = buyer country), wFirma vat_code "np" + NP
#        annotation.
#
# ⚠️  wFirma vat_code values are plan assumptions.  The accountant / sandbox
#     must confirm "222" (23%), reverse-charge code, and "np" (NP) before
#     shipping.  The constants below are marked TODO for that verification.
#
# Usage:
#   snapshot = {
#     "countrycode" => "DE",
#     "nip"         => "DE123456789",
#     "buyer_type"  => "company"
#   }
#   result = VatTreatment.for(snapshot)
#   # => { treatment: :eu_reverse_charge, vat_code: "np",
#   #      annotation: "Reverse charge / odwrotne obciążenie",
#   #      vies_valid: true }
class VatTreatment
  # EU/EEA member states whose businesses may qualify for reverse charge.
  # Source: EU Council Directive 2006/112/EC (updated for post-Brexit UK removal).
  EU_COUNTRY_CODES = %w[
    AT BE BG CY CZ DE DK EE ES FI FR GR HR HU IE IT LT LU LV MT NL PL
    PT RO SE SI SK
  ].to_set.freeze

  # TODO: confirm exact wFirma vat_code identifiers with the accountant /
  # sandbox before shipping.  Current assumptions:
  #   "222" → 23% PL VAT (standard rate)
  #   "np"  → NP (nie podlega — not subject to PL VAT; used for both
  #            reverse-charge and export/outside-scope)
  PL_STANDARD_VAT_CODE     = "222"
  NP_VAT_CODE              = "np"

  TREATMENTS = {
    pl_standard: {
      treatment:  :pl_standard,
      vat_code:   PL_STANDARD_VAT_CODE,
      annotation: nil
    },
    eu_reverse_charge: {
      treatment:  :eu_reverse_charge,
      vat_code:   NP_VAT_CODE,
      annotation: "Reverse charge / odwrotne obciążenie — art. 28b ustawy o VAT"
    },
    export_outside_scope: {
      treatment:  :export_outside_scope,
      vat_code:   NP_VAT_CODE,
      annotation: "Eksport usług — poza zakresem opodatkowania PL VAT (NP)"
    }
  }.freeze

  # Resolve VAT treatment from a billing snapshot hash.
  #
  # @param snapshot  [Hash]  billing_snapshot with string keys:
  #   "countrycode"  — ISO 3166-1 alpha-2 (e.g. "PL", "DE", "US")
  #   "buyer_type"   — "company" | "person" (optional; defaults to "person")
  #   "nip"          — VAT/tax number (required for companies)
  #   "vies_result"  — optional pre-resolved VIES result hash { "valid" => true/false }
  #                    if absent, ViesService.check is called live (only when live_vies: true)
  #
  # @param live_vies [Boolean]  whether to perform a live VIES network call.
  #   Pass false (the default) in test/CI or when wFirma is not configured —
  #   VIES is only commercially meaningful when invoicing is active.  With
  #   live_vies: false, EU non-PL companies get the conservative pl_standard
  #   fallback (vies_valid: nil) without any network access.
  #   PL and non-EU paths never call VIES regardless of this flag.
  #
  # @return [Hash]
  #   {
  #     treatment:  :pl_standard | :eu_reverse_charge | :export_outside_scope,
  #     vat_code:   String,
  #     annotation: String | nil,
  #     vies_valid: Boolean | nil   # nil for PL / non-EU (VIES not called)
  #   }
  def self.for(snapshot, live_vies: false)
    snapshot    = snapshot.with_indifferent_access
    countrycode = snapshot[:countrycode].to_s.upcase.strip
    buyer_type  = snapshot[:buyer_type].to_s
    nip         = snapshot[:nip].to_s.strip

    # Non-company buyers always get standard PL treatment (B2C path unchanged).
    return pl_standard(vies_valid: nil) unless buyer_type == "company"

    if countrycode == "PL"
      # PL company → always standard rate regardless of VIES (NIP, not VAT-UE)
      pl_standard(vies_valid: nil)

    elsif EU_COUNTRY_CODES.include?(countrycode)
      # EU company (non-PL): VIES determines reverse-charge eligibility, but
      # only when live_vies is true (i.e. wFirma is configured).  Without it
      # we apply the conservative pl_standard fallback — the sale always proceeds.
      unless live_vies
        Rails.logger.debug "[VatTreatment] VIES skipped (live_vies: false) for #{countrycode}/#{nip} — applying pl_standard fallback"
        return pl_standard(vies_valid: nil)
      end

      vies_result = resolve_vies(snapshot, countrycode, nip)
      if vies_result[:valid]
        eu_reverse_charge(vies_valid: true)
      else
        # Conservative fallback — cannot substantiate taxable-person status.
        Rails.logger.info "[VatTreatment] VIES invalid/unreachable for #{countrycode}/#{nip} — applying pl_standard fallback"
        pl_standard(vies_valid: false)
      end

    else
      # Non-EU country → export of services, outside scope of PL VAT.
      export_outside_scope(vies_valid: nil)
    end
  end

  # -- Private class methods ---------------------------------------------------

  # Use a pre-resolved vies_result from the snapshot when available (avoids
  # a redundant network call on re-processing); otherwise call ViesService live.
  # Only reached when live_vies: true.
  def self.resolve_vies(snapshot, countrycode, nip)
    pre = snapshot[:vies_result]
    return pre.with_indifferent_access if pre.present? && pre.is_a?(Hash)

    ViesService.check(nip, countrycode)
  end
  private_class_method :resolve_vies

  def self.pl_standard(vies_valid:)
    TREATMENTS[:pl_standard].merge(vies_valid: vies_valid)
  end
  private_class_method :pl_standard

  def self.eu_reverse_charge(vies_valid:)
    TREATMENTS[:eu_reverse_charge].merge(vies_valid: vies_valid)
  end
  private_class_method :eu_reverse_charge

  def self.export_outside_scope(vies_valid:)
    TREATMENTS[:export_outside_scope].merge(vies_valid: vies_valid)
  end
  private_class_method :export_outside_scope
end
