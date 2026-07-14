# frozen_string_literal: true

require "net/http"
require "uri"
require "nokogiri"

# WfirmaService
# =============
# Sends invoice requests to the wFirma XML API v2.
# Ported from cvadjustee's proven integration and adapted for qrgenie:
#  - Reads all invoice fields from `order.billing_snapshot` (not live user/product)
#    so an invoice always reflects terms-at-purchase even after a name/price change.
#  - Supports B2C (person) and B2B (company with NIP) contractors.
#  - Applies VAT treatment from the snapshot (resolved by VatTreatment at order time).
#  - create_correction_invoice issues a faktura korygująca referencing the original.
#
# Configuration:
#   WFIRMA_ACCESS_KEY, WFIRMA_SECRET_KEY, WFIRMA_APP_KEY — required to activate
#   WFIRMA_COMPANY_ID — scope requests to a specific company in the account
#     (keys are account-wide; without this the account default company is used)
#   WFIRMA_SERIES_ID — invoice series; falls back to the constant below
#
# ⚠️  wFirma field names for B2B contractors (nip, tax_id_type) and for
#     correction invoices (parent_id / corrected_invoice) are assumptions based
#     on the wFirma API docs.  Verify against the live sandbox before shipping.
#     Fields marked [VERIFY] below need confirmation.
#
# Usage:
#   svc = WfirmaService.new
#   result = svc.create_invoice(order)
#   # => { success: true, invoice_id: "12345", company_id: "67890" }
#   # => { success: false, error: "..." }
class WfirmaService
  API_BASE_URL = "https://api2.wfirma.pl"

  # Default series ID — override via WFIRMA_SERIES_ID env var.
  DEFAULT_SERIES_ID = "50030821"

  # [VERIFY-in-sandbox] Invoice <type> token. "normal_draft" = VAT invoice DRAFT
  # (faktura robocza): it takes NO number in the series and is NOT exported to
  # KSeF until a human approves it in the wFirma UI. This is the safe default —
  # the automation can never issue a live fiscal document on its own. Set
  # WFIRMA_INVOICE_TYPE="normal" to issue final invoices directly (higher risk).
  # Source: https://pomoc.wfirma.pl/-api-interfejs-dla-programistow
  DEFAULT_INVOICE_TYPE = "normal_draft"

  # [VERIFY-in-sandbox] Correction <type> token. wFirma documents draft variants
  # for regular invoices (normal_draft/bill_draft/margin_draft) but the draft
  # token for corrections (faktura korygująca) is NOT yet confirmed. Until it is,
  # corrections use the plain "correction" type, which DOES issue and export to
  # KSeF. Override via WFIRMA_CORRECTION_TYPE once the draft-correction token is
  # verified in the account. ⚠️ This means the refund path is not yet draft-safe.
  DEFAULT_CORRECTION_TYPE = "correction"

  def initialize
    @access_key      = ENV["WFIRMA_ACCESS_KEY"]
    @secret_key      = ENV["WFIRMA_SECRET_KEY"]
    @app_key         = ENV["WFIRMA_APP_KEY"]
    # wFirma API keys authenticate the ACCOUNT, not a company. An account can
    # hold several companies; without company_id the API uses the account's
    # DEFAULT company — which is NOT necessarily the one you want. Set
    # WFIRMA_COMPANY_ID to scope every request to the intended company.
    @company_id      = ENV["WFIRMA_COMPANY_ID"]
    @series_id       = ENV.fetch("WFIRMA_SERIES_ID", DEFAULT_SERIES_ID)
    @invoice_type    = ENV.fetch("WFIRMA_INVOICE_TYPE", DEFAULT_INVOICE_TYPE)
    @correction_type = ENV.fetch("WFIRMA_CORRECTION_TYPE", DEFAULT_CORRECTION_TYPE)
  end

  # Create a VAT invoice for the given Order.
  # All fields are read from order.billing_snapshot.
  #
  # @return [Hash] { success: true, invoice_id:, company_id: }
  #             or { success: false, error: }
  def create_invoice(order)
    return no_credentials unless credentials_present?

    xml_request = build_invoice_xml(order)
    response    = send_request("/invoices/add", xml_request)
    parse_invoice_response(response)
  rescue StandardError => e
    Rails.logger.error "[WfirmaService] create_invoice failed: #{e.class} — #{e.message}"
    { success: false, error: e.message }
  end

  # Download the PDF for an existing invoice.
  #
  # @return [Hash] { success: true, pdf_content: <binary String> }
  #             or { success: false, error: }
  def download_invoice(invoice_id, company_id)
    return no_credentials unless credentials_present?
    return { success: false, error: "Invoice ID is required" } if invoice_id.blank?
    return { success: false, error: "Company ID is required" } if company_id.blank?

    pdf = download_invoice_pdf(invoice_id, company_id)
    { success: true, pdf_content: pdf }
  rescue StandardError => e
    Rails.logger.error "[WfirmaService] download_invoice failed: #{e.class} — #{e.message}"
    { success: false, error: e.message }
  end

  # Create a correction invoice (faktura korygująca) for a refund.
  # References the original invoice via order.invoice_id.
  #
  # @param order                [Order]
  # @param refunded_amount_cents [Integer]  amount being refunded (may be partial)
  # @return [Hash] { success: true, correction_invoice_id:, company_id: }
  #             or { success: false, error: }
  #
  # ⚠️  parent_id field name [VERIFY] — confirm the wFirma field that links a
  #     correction to its parent invoice before going live.
  def create_correction_invoice(order, refunded_amount_cents)
    return no_credentials unless credentials_present?
    return { success: false, error: "Original invoice_id is required" } if order.invoice_id.blank?

    xml_request = build_correction_xml(order, refunded_amount_cents)
    response    = send_request("/invoices/add", xml_request)
    result      = parse_invoice_response(response)

    return result unless result[:success]

    { success: true,
      correction_invoice_id: result[:invoice_id],
      company_id:            result[:company_id] }
  rescue StandardError => e
    Rails.logger.error "[WfirmaService] create_correction_invoice failed: #{e.class} — #{e.message}"
    { success: false, error: e.message }
  end

  private

  # ── XML builders ─────────────────────────────────────────────────────────────

  def build_invoice_xml(order)
    snap      = snapshot(order)
    buyer     = snap.fetch("buyer", {}).with_indifferent_access
    line_item = snap.fetch("line_item", {}).with_indifferent_access
    vat       = vat_for(snap)
    amount    = snap_amount(line_item, order)
    currency  = line_item.fetch("currency", "PLN").upcase

    builder = Nokogiri::XML::Builder.new(encoding: "UTF-8") do |xml|
      xml.api do
        xml.invoices do
          xml.invoice do
            xml.price_type "brutto"
            build_contractor(xml, buyer)
            xml.series { xml.id @series_id }
            xml.type @invoice_type
            xml.currency currency
            build_vat_contents(xml, amount, vat)
            xml.paymentmethod "payment_card"
            xml.alreadypaid       format("%.2f", amount / 100.0)
            xml.alreadypaid_initial format("%.2f", amount / 100.0)
            xml.paymentdate order.created_at.strftime("%F")
            xml.paymentstate "paid"
            xml.invoicecontents do
              xml.invoicecontent do
                xml.name  line_item.fetch("product_name", "Subscription")
                xml.count "1.0000"
                xml.unit_count "1.0000"
                xml.price format("%.2f", amount / 100.0)
                xml.unit "month"
              end
            end
            # Reverse-charge / NP annotation goes into the note field [VERIFY field name]
            xml.notes vat[:annotation] if vat[:annotation].present?
          end
        end
      end
    end

    builder.to_xml
  end

  def build_correction_xml(order, refunded_amount_cents)
    snap             = snapshot(order)
    buyer            = snap.fetch("buyer", {}).with_indifferent_access
    line_item        = snap.fetch("line_item", {}).with_indifferent_access
    vat              = vat_for(snap)
    original_amount  = snap_amount(line_item, order)
    corrected_amount = original_amount - refunded_amount_cents.to_i
    currency         = line_item.fetch("currency", "PLN").upcase

    builder = Nokogiri::XML::Builder.new(encoding: "UTF-8") do |xml|
      xml.api do
        xml.invoices do
          xml.invoice do
            xml.type @correction_type
            # [VERIFY] correct field name linking correction to parent invoice
            xml.parent_id order.invoice_id
            xml.correction_reason "Zwrot płatności"
            xml.price_type "brutto"
            build_contractor(xml, buyer)
            xml.series { xml.id @series_id }
            xml.currency currency
            build_vat_contents(xml, corrected_amount, vat)
            xml.paymentmethod "payment_card"
            xml.alreadypaid       format("%.2f", corrected_amount / 100.0)
            xml.alreadypaid_initial format("%.2f", corrected_amount / 100.0)
            xml.paymentstate "paid"
            xml.invoicecontents do
              xml.invoicecontent do
                xml.name  line_item.fetch("product_name", "Subscription")
                xml.count "1.0000"
                xml.unit_count "1.0000"
                xml.price format("%.2f", corrected_amount / 100.0)
                xml.unit "month"
              end
            end
          end
        end
      end
    end

    builder.to_xml
  end

  # Build the <contractor> block.  Receives the pre-extracted `buyer` sub-hash
  # from the billing_snapshot (snap["buyer"]).  For B2B buyers includes
  # company_name and NIP.
  #
  # ⚠️  [VERIFY] wFirma field names for B2B:
  #   - <nip> — the contractor NIP/VAT number field name
  #   - <tax_id_type> — "nip" for PL; appropriate type for non-PL EU buyers
  #   Confirm these against wFirma's /contractors/add schema before going live.
  def build_contractor(xml, buyer)
    xml.contractor do
      if buyer["buyer_type"] == "company"
        # Use presence-based fallback: fetch only uses the default when the key
        # is ABSENT, but billing_snapshot always writes "company_name" (even if
        # nil for a misconfigured buyer), so fetch would return nil.
        xml.name buyer["company_name"].presence || buyer["name"].presence || ""
        xml.nip     buyer["nip"] if buyer["nip"].present?          # [VERIFY field name]
        xml.tax_id_type tax_id_type_for(buyer)                     # [VERIFY field name]
      else
        xml.name buyer["name"].presence || ""
      end
      xml.email   buyer["email"]       if buyer["email"].present?
      xml.zip     buyer["zip"]         if buyer["zip"].present?
      xml.city    buyer["city"]        if buyer["city"].present?
      xml.street  buyer["street"]      if buyer["street"].present?
      xml.country buyer["countrycode"] if buyer["countrycode"].present?
    end
  end

  def build_vat_contents(xml, amount_cents, vat)
    xml.vat_contents do
      xml.vat_content do
        xml.brutto format("%.2f", amount_cents / 100.0)
        xml.gtu
        xml.vat_code { xml.id vat[:vat_code] }
      end
    end
  end

  # ── Helpers ──────────────────────────────────────────────────────────────────

  def snapshot(order)
    (order.billing_snapshot || {}).with_indifferent_access
  end

  # Resolve VAT treatment from the snapshot.  The snapshot stores the
  # pre-resolved vat_code and vat_annotation written by PaymentEventHandler at
  # order time, so we read them directly — no redundant VIES call needed.
  # Falls back to VatTreatment.for only for orders created before the nested
  # snapshot shape was introduced (legacy flat snapshots).
  def vat_for(snap)
    if snap["vat_code"].present?
      # Pre-resolved at order time in the nested snapshot shape.
      { vat_code: snap["vat_code"], annotation: snap["vat_annotation"] }
    elsif snap["vat_treatment"].present?
      # Transitional: flat snapshot with vat_treatment but no vat_code.
      treatment = snap["vat_treatment"].to_sym
      VatTreatment::TREATMENTS.fetch(treatment, VatTreatment::TREATMENTS[:pl_standard])
    else
      VatTreatment.for(snap)
    end
  end

  # Amount in cents: read from the line_item sub-hash; fall back to
  # order.amount_cents for legacy flat snapshots.
  #
  # @param line_item [HashWithIndifferentAccess]  snap["line_item"]
  def snap_amount(line_item, order)
    line_item["amount_cents"].presence&.to_i || order.amount_cents
  end

  # [VERIFY] tax_id_type values for wFirma.  "nip" for PL; non-PL EU buyers
  # may require a different type identifier.  Confirm before going live.
  #
  # @param buyer [HashWithIndifferentAccess]  snap["buyer"]
  def tax_id_type_for(buyer)
    buyer["countrycode"]&.upcase == "PL" ? "nip" : "vat_eu"
  end

  # ── HTTP ─────────────────────────────────────────────────────────────────────

  def send_request(endpoint, xml_body)
    # company_id scopes the write to the intended company (see #initialize).
    query = "outputFormat=xml&inputFormat=xml"
    query += "&company_id=#{@company_id}" if @company_id.present?
    uri  = URI.parse("#{API_BASE_URL}#{endpoint}?#{query}")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl      = true
    http.verify_mode  = OpenSSL::SSL::VERIFY_PEER
    http.open_timeout = 10
    http.read_timeout = 30

    request = Net::HTTP::Post.new(uri.request_uri)
    request["accessKey"]    = @access_key
    request["secretKey"]    = @secret_key
    request["appKey"]       = @app_key
    request["Content-Type"] = "application/xml"
    request["Accept"]       = "application/xml"
    request.body = xml_body

    response = http.request(request)
    unless response.code == "200"
      raise "wFirma HTTP #{response.code}: #{response.body.to_s[0, 400]}"
    end

    response.body
  end

  def download_invoice_pdf(invoice_id, company_id)
    # Scope to the configured company when set, else fall back to the id stored
    # from the create response.
    scope = @company_id.presence || company_id
    uri  = URI.parse("#{API_BASE_URL}/invoices/download/#{invoice_id}?outputFormat=xml&inputFormat=xml&companyId=#{scope}")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl      = true
    http.verify_mode  = OpenSSL::SSL::VERIFY_PEER
    http.open_timeout = 10
    http.read_timeout = 60

    request = Net::HTTP::Get.new(uri.request_uri)
    request["accessKey"] = @access_key
    request["secretKey"] = @secret_key
    request["appKey"]    = @app_key
    request["Accept"]    = "application/pdf"

    response = http.request(request)
    unless response.code == "200"
      raise "wFirma download HTTP #{response.code}: #{response.message}"
    end

    unless response.body.start_with?("%PDF")
      raise "wFirma returned non-PDF content (content-type: #{response.content_type})"
    end

    response.body
  end

  # ── Response parsing ─────────────────────────────────────────────────────────

  def parse_invoice_response(response_body)
    doc         = Nokogiri::XML(response_body)
    status_code = doc.at_xpath("//status/code")&.text

    if status_code == "OK"
      invoice_id = doc.at_xpath("//invoice/id")&.text
      company_id = doc.at_xpath("//invoice/company_detail/id")&.text

      if invoice_id.present? && company_id.present?
        { success: true, invoice_id: invoice_id, company_id: company_id }
      else
        { success: false, error: "Invoice ID or Company ID missing in wFirma response" }
      end
    else
      error = doc.at_xpath("//status/message")&.text || "Unknown wFirma error"
      { success: false, error: "wFirma API error: #{error}" }
    end
  rescue StandardError => e
    { success: false, error: "Failed to parse wFirma response: #{e.message}" }
  end

  def credentials_present?
    @access_key.present? && @secret_key.present? && @app_key.present?
  end

  def no_credentials
    { success: false, error: "wFirma credentials not configured" }
  end
end
