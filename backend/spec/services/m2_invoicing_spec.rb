# frozen_string_literal: true

require "rails_helper"

# M2 Invoicing Test Suite
# =======================
# Covers: NipValidator, ViesService, VatTreatment, WfirmaService,
#         InvoicingJob, RefundInvoicingJob, PaymentEventHandler
#         (billing snapshot + invoicing triggers), User#has_complete_billing?
#
# CRITICAL: ALL external HTTP is stubbed.
#   - WfirmaService#send_request → never reaches api2.wfirma.pl
#   - ViesService.check          → never reaches the VIES endpoint
# Live wFirma credentials are present in ENV; an uninstructed real call
# issues a production invoice that cannot be easily undone.

# ── Shared helpers ─────────────────────────────────────────────────────────────

# Derives a real billing_snapshot by calling PaymentEventHandler#build_billing_snapshot
# directly (via send on an allocated instance so we skip initialize).
#
# This is the canonical fixture source — any change to build_billing_snapshot's
# output shape will immediately break specs that rely on this helper, which is
# intentional: the tests are coupled to the real handler output, not a hand-crafted
# copy that could drift silently.
#
# ViesService.check is stubbed to return { valid:, name:, checked_at: } before
# this helper is called; the caller controls the stub value.
#
# @param user_attrs      [Hash]  merged into default User build attributes
# @param product_attrs   [Hash]  merged into default Product build attributes
# @param session_data    [Hash]  merged into the minimal session_data stub
# @return [Hash]  the nested snapshot (buyer/line_item + top-level vat fields)
def real_snapshot(user_attrs: {}, product_attrs: {}, session_data: {})
  user = build(
    :user,
    {
      name:         "Jan Kowalski",
      email:        "jan@example.com",
      buyer_type:   "person",
      company_name: nil,
      nip:          nil,
      street:       "ul. Marszałkowska 1",
      city:         "Warszawa",
      zip:          "00-001",
      countrycode:  "PL"
    }.merge(user_attrs)
  )

  product = build(
    :product,
    {
      name:         "Pro Plan",
      plan_key:     "pro",
      interval:     "month",
      amount_cents: 1900,
      currency:     "PLN"
    }.merge(product_attrs)
  )

  session = {
    "amount_total"     => 1900,
    "currency"         => "pln",
    "subscription"     => nil,
    "customer_details" => { "address" => {} }
  }.merge(session_data)

  # Call the private method on an allocated handler instance (no event needed).
  # If PaymentEventHandler#build_billing_snapshot ever changes its output shape,
  # every spec that uses real_snapshot will fail — that's the early-warning signal.
  handler = PaymentEventHandler.allocate
  handler.send(:build_billing_snapshot, user, product, session)
end

# Convenience wrapper around real_snapshot for the common PL-person-buyer case.
# Accepts the same buyer: / line_item: / top-level keyword overrides that the
# old hand-crafted helper accepted, but merges them on top of the real handler
# output instead of a static hash.
def billing_snapshot_for(buyer_type: "person", countrycode: "PL",
                         buyer: {}, line_item: {}, **overrides)
  snap = real_snapshot(
    user_attrs: {
      buyer_type:   buyer_type,
      countrycode:  countrycode,
      company_name: buyer_type == "company" ? "ACME Sp. z o.o." : nil,
      nip:          buyer_type == "company" ? "5261040828" : nil
    }
  )
  # Deep-merge caller overrides so individual specs can tweak specific fields
  # without rebuilding the entire snapshot.
  snap["buyer"]     = snap["buyer"].merge(buyer)     if buyer.any?
  snap["line_item"] = snap["line_item"].merge(line_item) if line_item.any?
  snap.merge(overrides)
end

# Minimal wFirma "OK" XML response for create/correction.
def wfirma_ok_xml(invoice_id: "111", company_id: "999")
  <<~XML
    <?xml version="1.0" encoding="UTF-8"?>
    <api>
      <invoices>
        <invoice>
          <id>#{invoice_id}</id>
          <company_detail>
            <id>#{company_id}</id>
          </company_detail>
        </invoice>
      </invoices>
      <status>
        <code>OK</code>
      </status>
    </api>
  XML
end

# Minimal wFirma error XML response.
def wfirma_error_xml(message: "Forbidden")
  <<~XML
    <?xml version="1.0" encoding="UTF-8"?>
    <api>
      <status>
        <code>ERROR</code>
        <message>#{message}</message>
      </status>
    </api>
  XML
end

# ── Section 1: NipValidator ────────────────────────────────────────────────────

RSpec.describe NipValidator do
  describe ".valid?" do
    # Known-good Polish NIPs
    it "accepts 5261040828 (PKO BP)" do
      expect(described_class.valid?("5261040828")).to be true
    end

    it "accepts a NIP supplied with hyphens" do
      # 526-104-08-28 is the same NIP with formatting
      expect(described_class.valid?("526-104-08-28")).to be true
    end

    it "accepts a NIP supplied with spaces" do
      expect(described_class.valid?("526 104 08 28")).to be true
    end

    it "rejects a NIP with a wrong checksum digit" do
      # Modify the last digit of a valid NIP
      expect(described_class.valid?("5261040829")).to be false
    end

    it "rejects a NIP starting with 0" do
      expect(described_class.valid?("0261040828")).to be false
    end

    it "rejects a NIP that is too short" do
      expect(described_class.valid?("526104082")).to be false
    end

    it "rejects a NIP that is too long" do
      expect(described_class.valid?("52610408280")).to be false
    end

    it "rejects nil" do
      expect(described_class.valid?(nil)).to be false
    end

    it "rejects an empty string" do
      expect(described_class.valid?("")).to be false
    end

    it "rejects all-zeros" do
      expect(described_class.valid?("0000000000")).to be false
    end

    it "rejects non-numeric strings of 10 chars" do
      expect(described_class.valid?("abcdefghij")).to be false
    end

    # The implementation guards against checksum == 10 (mathematically impossible
    # for a real NIP but defensive per the spec).  Verify the guard fires by
    # finding a digit combination whose weighted sum ≡ 10 (mod 11).
    it "rejects when the weighted checksum would equal 10" do
      weights = [6, 5, 7, 2, 3, 4, 5, 6, 7]
      found = nil
      (1..9).each do |d0|
        (0..9).each do |d1|
          (0..9).each do |d2|
            total = d0 * weights[0] + d1 * weights[1] + d2 * weights[2]
            if total % 11 == 10
              # Pad the rest with zeros to form a 10-digit string.
              # The last digit (d9) won't match checksum==10 per the guard.
              found = [d0, d1, d2, 0, 0, 0, 0, 0, 0, 0].join
              break
            end
          end
          break if found
        end
        break if found
      end

      if found
        expect(described_class.valid?(found)).to be false
      else
        skip "No checksum-10 NIP found in search range"
      end
    end
  end
end

# ── Section 2: ViesService ─────────────────────────────────────────────────────

RSpec.describe ViesService do
  describe ".check" do
    let(:country) { "DE" }
    let(:number)  { "123456789" }
    let(:cache_key) { "vies:DE:123456789" }

    # ── 2a: cache hit ───────────────────────────────────────────────────────────

    context "when the result is already cached" do
      let(:cached_result) do
        { valid: true, name: "SOME COMPANY GMBH", checked_at: 1.hour.ago }
      end

      before do
        # Stub Rails.cache directly — the test env uses :null_store which
        # discards writes, so we stub read to return the pre-computed result.
        allow(Rails.cache).to receive(:read).with(cache_key).and_return(cached_result)
      end

      it "returns the cached value without making a network call" do
        # Net::HTTP.new must never be called when the cache hits
        expect(Net::HTTP).not_to receive(:new)
        result = described_class.check(number, country)
        expect(result).to eq(cached_result)
      end
    end

    # ── 2b: cache miss — successful VIES response ───────────────────────────────

    context "when there is no cached result" do
      let(:mock_http) { instance_double(Net::HTTP) }
      let(:vies_xml) do
        <<~XML
          <soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/">
            <soapenv:Body>
              <checkVatResponse>
                <valid>true</valid>
                <name>TEST COMPANY GMBH</name>
              </checkVatResponse>
            </soapenv:Body>
          </soapenv:Envelope>
        XML
      end
      let(:mock_response) do
        resp = instance_double(Net::HTTPSuccess)
        allow(resp).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
        allow(resp).to receive(:body).and_return(vies_xml)
        resp
      end
      let(:mock_post) do
        p = instance_double(Net::HTTP::Post)
        allow(p).to receive(:[]=)
        allow(p).to receive(:body=)
        p
      end

      before do
        allow(Rails.cache).to receive(:read).with(cache_key).and_return(nil)
        allow(Rails.cache).to receive(:write)
        allow(Net::HTTP).to receive(:new).and_return(mock_http)
        allow(mock_http).to receive(:use_ssl=)
        allow(mock_http).to receive(:open_timeout=)
        allow(mock_http).to receive(:read_timeout=)
        allow(Net::HTTP::Post).to receive(:new).and_return(mock_post)
        allow(mock_http).to receive(:request).with(mock_post).and_return(mock_response)
      end

      it "calls the VIES endpoint and returns a valid result" do
        result = described_class.check(number, country)
        expect(result[:valid]).to be true
        expect(result[:name]).to eq("TEST COMPANY GMBH")
        expect(result[:checked_at]).to be_within(5.seconds).of(Time.current)
      end

      it "writes the result to cache" do
        expect(Rails.cache).to receive(:write).with(cache_key, anything, expires_in: anything)
        described_class.check(number, country)
      end
    end

    # ── 2c: VIES returns valid: false ────────────────────────────────────────────

    context "when VIES returns valid: false" do
      let(:mock_http) { instance_double(Net::HTTP) }
      let(:invalid_xml) do
        <<~XML
          <soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/">
            <soapenv:Body>
              <checkVatResponse>
                <valid>false</valid>
                <name>---</name>
              </checkVatResponse>
            </soapenv:Body>
          </soapenv:Envelope>
        XML
      end
      let(:mock_response) do
        resp = instance_double(Net::HTTPSuccess)
        allow(resp).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
        allow(resp).to receive(:body).and_return(invalid_xml)
        resp
      end
      let(:mock_post) do
        p = instance_double(Net::HTTP::Post)
        allow(p).to receive(:[]=)
        allow(p).to receive(:body=)
        p
      end

      before do
        allow(Rails.cache).to receive(:read).and_return(nil)
        allow(Rails.cache).to receive(:write)
        allow(Net::HTTP).to receive(:new).and_return(mock_http)
        allow(mock_http).to receive(:use_ssl=)
        allow(mock_http).to receive(:open_timeout=)
        allow(mock_http).to receive(:read_timeout=)
        allow(Net::HTTP::Post).to receive(:new).and_return(mock_post)
        allow(mock_http).to receive(:request).with(mock_post).and_return(mock_response)
      end

      it "returns valid: false and nil name" do
        result = described_class.check("999999999", "DE")
        expect(result[:valid]).to be false
        expect(result[:name]).to be_nil
      end
    end

    # ── 2d: network timeout ───────────────────────────────────────────────────────

    context "when the network raises a timeout" do
      before do
        allow(Rails.cache).to receive(:read).and_return(nil)
        allow(Rails.cache).to receive(:write)
        allow(Net::HTTP).to receive(:new).and_raise(Net::OpenTimeout, "timed out")
      end

      it "does not raise" do
        expect { described_class.check(number, country) }.not_to raise_error
      end

      it "returns valid: false with a checked_at timestamp" do
        result = described_class.check(number, country)
        expect(result[:valid]).to be false
        expect(result[:name]).to be_nil
        expect(result[:checked_at]).to be_within(5.seconds).of(Time.current)
      end
    end

    # ── 2e: country prefix stripped ───────────────────────────────────────────────

    context "when the country prefix is included in the VAT number" do
      let(:mock_http) { instance_double(Net::HTTP) }
      let(:mock_post) do
        p = instance_double(Net::HTTP::Post)
        allow(p).to receive(:[]=)
        p
      end

      before do
        allow(Rails.cache).to receive(:read).and_return(nil)
        allow(Rails.cache).to receive(:write)
        allow(Net::HTTP).to receive(:new).and_return(mock_http)
        allow(mock_http).to receive(:use_ssl=)
        allow(mock_http).to receive(:open_timeout=)
        allow(mock_http).to receive(:read_timeout=)
        allow(Net::HTTP::Post).to receive(:new).and_return(mock_post)
        @soap_body = nil
        allow(mock_post).to receive(:body=) { |b| @soap_body = b }
        mock_response = instance_double(Net::HTTPSuccess)
        allow(mock_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
        allow(mock_response).to receive(:body).and_return("<valid>true</valid><name>CO</name>")
        allow(mock_http).to receive(:request).with(mock_post).and_return(mock_response)
      end

      it "strips the country prefix before sending to VIES" do
        described_class.check("DE123456789", "DE")
        expect(@soap_body).to include("<urn:vatNumber>123456789</urn:vatNumber>")
        expect(@soap_body).not_to include("<urn:vatNumber>DE123456789")
      end
    end

    # ── 2f: cache read raises (backend outage) ────────────────────────────────

    context "when Rails.cache.read raises a StandardError (cache backend outage)" do
      before do
        allow(Rails.cache).to receive(:read).and_raise(StandardError, "Redis connection refused")
      end

      it "does not raise" do
        expect { described_class.check(number, country) }.not_to raise_error
      end

      it "returns valid: false with a checked_at timestamp" do
        result = described_class.check(number, country)
        expect(result[:valid]).to be false
        expect(result[:name]).to be_nil
        expect(result[:checked_at]).to be_within(5.seconds).of(Time.current)
      end

      it "does not attempt a network call (no partial work after cache failure)" do
        expect(Net::HTTP).not_to receive(:new)
        described_class.check(number, country)
      end
    end

    # ── 2g: cache write raises (backend outage after successful VIES fetch) ──────

    context "when Rails.cache.write raises after a successful VIES fetch" do
      let(:mock_http) { instance_double(Net::HTTP) }
      let(:vies_xml) do
        <<~XML
          <soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/">
            <soapenv:Body>
              <checkVatResponse>
                <valid>true</valid>
                <name>WRITE FAIL CO</name>
              </checkVatResponse>
            </soapenv:Body>
          </soapenv:Envelope>
        XML
      end
      let(:mock_response) do
        resp = instance_double(Net::HTTPSuccess)
        allow(resp).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
        allow(resp).to receive(:body).and_return(vies_xml)
        resp
      end
      let(:mock_post) do
        p = instance_double(Net::HTTP::Post)
        allow(p).to receive(:[]=)
        allow(p).to receive(:body=)
        p
      end

      before do
        allow(Rails.cache).to receive(:read).and_return(nil)
        allow(Rails.cache).to receive(:write).and_raise(StandardError, "Redis write timeout")
        allow(Net::HTTP).to receive(:new).and_return(mock_http)
        allow(mock_http).to receive(:use_ssl=)
        allow(mock_http).to receive(:open_timeout=)
        allow(mock_http).to receive(:read_timeout=)
        allow(Net::HTTP::Post).to receive(:new).and_return(mock_post)
        allow(mock_http).to receive(:request).with(mock_post).and_return(mock_response)
      end

      it "does not raise" do
        expect { described_class.check(number, country) }.not_to raise_error
      end

      it "still returns the valid VIES result despite the write failure" do
        result = described_class.check(number, country)
        expect(result[:valid]).to be true
        expect(result[:name]).to eq("WRITE FAIL CO")
      end
    end
  end
end

# ── Section 3: VatTreatment ────────────────────────────────────────────────────

RSpec.describe VatTreatment do
  # We stub ViesService.check for all EU-company cases to avoid network calls.

  describe ".for" do
    context "when buyer_type is 'person' (B2C)" do
      it "always returns pl_standard regardless of country" do
        %w[PL DE US].each do |cc|
          snapshot = { "buyer_type" => "person", "countrycode" => cc, "nip" => "" }
          result   = described_class.for(snapshot)
          expect(result[:treatment]).to eq(:pl_standard), "expected pl_standard for #{cc}"
          expect(result[:vies_valid]).to be_nil
        end
      end
    end

    context "when buyer is a PL company" do
      let(:snapshot) do
        { "buyer_type" => "company", "countrycode" => "PL", "nip" => "5261040828" }
      end

      it "returns pl_standard without calling VIES" do
        expect(ViesService).not_to receive(:check)
        result = described_class.for(snapshot)
        expect(result[:treatment]).to eq(:pl_standard)
        expect(result[:vat_code]).to eq("222")
        expect(result[:vies_valid]).to be_nil
      end
    end

    context "when buyer is an EU company with a VIES-valid number (live_vies: true)" do
      let(:snapshot) do
        { "buyer_type" => "company", "countrycode" => "DE", "nip" => "DE123456789" }
      end

      before do
        allow(ViesService).to receive(:check)
          .with("DE123456789", "DE")
          .and_return({ valid: true, name: "TEST GMBH", checked_at: Time.current })
      end

      it "returns eu_reverse_charge with vat_code np" do
        result = described_class.for(snapshot, live_vies: true)
        expect(result[:treatment]).to eq(:eu_reverse_charge)
        expect(result[:vat_code]).to eq("np")
        expect(result[:vies_valid]).to be true
        expect(result[:annotation]).to include("Reverse charge")
      end
    end

    context "when buyer is an EU company with VIES-invalid number (live_vies: true)" do
      let(:snapshot) do
        { "buyer_type" => "company", "countrycode" => "DE", "nip" => "DE000000000" }
      end

      before do
        allow(ViesService).to receive(:check)
          .with("DE000000000", "DE")
          .and_return({ valid: false, name: nil, checked_at: Time.current })
      end

      it "falls back to pl_standard with vies_valid: false" do
        result = described_class.for(snapshot, live_vies: true)
        expect(result[:treatment]).to eq(:pl_standard)
        expect(result[:vat_code]).to eq("222")
        expect(result[:vies_valid]).to be false
      end
    end

    context "when buyer is an EU company and live_vies: false (wFirma not configured)" do
      # This is the test/CI path — ViesService.check must NEVER be called.
      let(:snapshot) do
        { "buyer_type" => "company", "countrycode" => "DE", "nip" => "DE123456789" }
      end

      it "does not call ViesService" do
        expect(ViesService).not_to receive(:check)
        described_class.for(snapshot, live_vies: false)
      end

      it "returns pl_standard conservative fallback with vies_valid: nil" do
        result = described_class.for(snapshot, live_vies: false)
        expect(result[:treatment]).to eq(:pl_standard)
        expect(result[:vat_code]).to eq("222")
        expect(result[:vies_valid]).to be_nil
      end

      it "also does not call ViesService when live_vies is omitted (default false)" do
        expect(ViesService).not_to receive(:check)
        described_class.for(snapshot)
      end
    end

    context "when buyer is a non-EU company (e.g. US)" do
      let(:snapshot) do
        { "buyer_type" => "company", "countrycode" => "US", "nip" => "123456789" }
      end

      it "returns export_outside_scope without calling VIES" do
        expect(ViesService).not_to receive(:check)
        result = described_class.for(snapshot)
        expect(result[:treatment]).to eq(:export_outside_scope)
        expect(result[:vat_code]).to eq("np")
        expect(result[:vies_valid]).to be_nil
        expect(result[:annotation]).to include("NP")
      end
    end

    context "when snapshot already contains a pre-resolved vies_result" do
      let(:snapshot) do
        {
          "buyer_type"   => "company",
          "countrycode"  => "FR",
          "nip"          => "FR12345678901",
          "vies_result"  => { "valid" => true, "name" => "SOCIETE SA" }
        }
      end

      it "uses the pre-resolved result and does not call ViesService" do
        expect(ViesService).not_to receive(:check)
        result = described_class.for(snapshot, live_vies: true)
        expect(result[:treatment]).to eq(:eu_reverse_charge)
      end
    end

    context "with every EU country code (live_vies: true)" do
      # Sanity: all EU countries (excluding PL) + valid VIES → eu_reverse_charge.
      eu_non_pl = VatTreatment::EU_COUNTRY_CODES.to_a - ["PL"]

      eu_non_pl.each do |cc|
        it "resolves #{cc} company to eu_reverse_charge when VIES is valid" do
          allow(ViesService).to receive(:check).and_return(
            { valid: true, name: "COMPANY", checked_at: Time.current }
          )
          snapshot = { "buyer_type" => "company", "countrycode" => cc, "nip" => "#{cc}123" }
          result   = described_class.for(snapshot, live_vies: true)
          expect(result[:treatment]).to eq(:eu_reverse_charge), "#{cc} should be eu_reverse_charge"
        end
      end
    end
  end
end

# ── Section 4: WfirmaService ───────────────────────────────────────────────────

RSpec.describe WfirmaService do
  # We stub `credentials_present?` or `send_request` depending on the scenario.
  # Net::HTTP.new is forbidden in all contexts — any call that reaches the wire
  # is a bug.

  before do
    allow(Net::HTTP).to receive(:new).and_raise(
      "SPEC SAFETY: WfirmaService attempted a real HTTP call — stub send_request"
    )
  end

  let(:svc) { described_class.new }

  def stub_credentials(present: true)
    allow(svc).to receive(:credentials_present?).and_return(present)
  end

  def stub_send_request_ok(invoice_id: "111", company_id: "999")
    allow(svc).to receive(:send_request).and_return(wfirma_ok_xml(invoice_id: invoice_id, company_id: company_id))
  end

  def stub_send_request_error(message: "Forbidden")
    allow(svc).to receive(:send_request).and_return(wfirma_error_xml(message: message))
  end

  # ── 4a: no credentials guard ──────────────────────────────────────────────────

  describe "when wFirma credentials are absent" do
    before { stub_credentials(present: false) }

    # build is fine here — credentials guard fires before build_invoice_xml (no strftime needed)
    let(:order) { build(:order, :succeeded, billing_snapshot: billing_snapshot_for) }

    it "create_invoice returns success: false without calling the API" do
      expect(svc).not_to receive(:send_request)
      result = svc.create_invoice(order)
      expect(result[:success]).to be false
      expect(result[:error]).to include("credentials")
    end

    it "create_correction_invoice returns success: false" do
      order.invoice_id = "123"
      expect(svc).not_to receive(:send_request)
      result = svc.create_correction_invoice(order, 1900)
      expect(result[:success]).to be false
      expect(result[:error]).to include("credentials")
    end

    it "download_invoice returns success: false" do
      expect(svc).not_to receive(:send_request)
      result = svc.download_invoice("123", "999")
      expect(result[:success]).to be false
      expect(result[:error]).to include("credentials")
    end
  end

  # ── 4b: create_invoice — B2C (person) ────────────────────────────────────────

  describe "#create_invoice" do
    before { stub_credentials }

    context "B2C buyer (person)" do
      # create (not build) so created_at is set — build_invoice_xml calls order.created_at.strftime
      let(:snap) { billing_snapshot_for(buyer_type: "person", countrycode: "PL") }
      let(:order) { create(:order, :succeeded, billing_snapshot: snap) }

      before { stub_send_request_ok(invoice_id: "200", company_id: "500") }

      it "returns success: true with invoice_id and company_id" do
        result = svc.create_invoice(order)
        expect(result[:success]).to be true
        expect(result[:invoice_id]).to eq("200")
        expect(result[:company_id]).to eq("500")
      end

      it "sends XML to the /invoices/add endpoint" do
        expect(svc).to receive(:send_request)
          .with("/invoices/add", anything)
          .and_return(wfirma_ok_xml)
        svc.create_invoice(order)
      end

      it "includes the buyer name in the XML contractor block" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml }
        svc.create_invoice(order)
        expect(sent_xml).to include("Jan Kowalski")
      end

      it "does not include <nip> in the XML for a person buyer" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml }
        svc.create_invoice(order)
        expect(sent_xml).not_to include("<nip>")
      end

      it "reflects the amount from line_item in <brutto> and <price>" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml }
        svc.create_invoice(order)
        # 1900 cents → "19.00"
        expect(sent_xml).to include("<brutto>19.00</brutto>")
        expect(sent_xml).to include("<price>19.00</price>")
      end

      it "reflects the product_name from line_item in invoicecontent <name>" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml }
        svc.create_invoice(order)
        expect(sent_xml).to include("<name>Pro Plan</name>")
      end

      # M2-FIX-14: invoices are created as DRAFTS (faktura robocza) so they take
      # no number and are NOT exported to KSeF until a human approves them.
      it "emits <type>normal_draft</type> (draft, not auto-exported to KSeF)" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml }
        svc.create_invoice(order)
        expect(sent_xml).to include("<type>normal_draft</type>")
        expect(sent_xml).not_to include("<type>normal</type>")
      end

      it "honours WFIRMA_INVOICE_TYPE override (e.g. 'normal' for final invoices)" do
        allow(ENV).to receive(:fetch).and_call_original
        allow(ENV).to receive(:fetch).with("WFIRMA_INVOICE_TYPE", anything).and_return("normal")
        override_svc = WfirmaService.new
        allow(override_svc).to receive(:credentials_present?).and_return(true)
        sent_xml = nil
        allow(override_svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml }
        override_svc.create_invoice(order)
        expect(sent_xml).to include("<type>normal</type>")
      end
    end

    # ── 4c: create_invoice — B2B (PL company) ───────────────────────────────────

    context "B2B buyer (PL company)" do
      let(:snap) do
        billing_snapshot_for(
          buyer_type: "company", countrycode: "PL",
          buyer: { "company_name" => "ACME Sp. z o.o.", "nip" => "5261040828" }
        )
      end
      let(:order) { create(:order, :succeeded, billing_snapshot: snap) }

      before { stub_send_request_ok(invoice_id: "300", company_id: "500") }

      it "returns success: true" do
        result = svc.create_invoice(order)
        expect(result[:success]).to be true
        expect(result[:invoice_id]).to eq("300")
      end

      it "includes company_name and NIP in the XML" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml(invoice_id: "300", company_id: "500") }
        svc.create_invoice(order)
        expect(sent_xml).to include("ACME Sp. z o.o.")
        expect(sent_xml).to include("5261040828")
      end

      it "uses tax_id_type 'nip' for PL company" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml(invoice_id: "300", company_id: "500") }
        svc.create_invoice(order)
        expect(sent_xml).to include("<tax_id_type>nip</tax_id_type>")
      end

      it "reflects the amount from the real snapshot line_item in the XML" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml(invoice_id: "300", company_id: "500") }
        svc.create_invoice(order)
        expect(sent_xml).to include("<brutto>19.00</brutto>")
        expect(sent_xml).to include("<price>19.00</price>")
      end
    end

    # ── 4d: create_invoice — B2B EU reverse charge ───────────────────────────────

    context "B2B buyer (EU non-PL company, reverse charge)" do
      # ViesService.check is called by build_billing_snapshot via VatTreatment.for
      # when the buyer is a non-PL EU company.  Stub it here so real_snapshot
      # (which drives the fixture) never touches the network.
      before do
        allow(ViesService).to receive(:check).and_return(
          { valid: true, name: "EU GMBH", checked_at: Time.current }
        )
      end

      let(:snap) do
        billing_snapshot_for(
          buyer_type:  "company",
          countrycode: "DE",
          buyer: {
            "name"         => "Hans Müller",
            "email"        => "hans@example.de",
            "company_name" => "EU GmbH",
            "nip"          => "DE123456789",
            "street"       => "Hauptstr. 1",
            "city"         => "Berlin",
            "zip"          => "10115"
          },
          line_item: { "currency" => "EUR" },
          "vat_treatment"  => "eu_reverse_charge",
          "vat_code"       => "np",
          "vat_annotation" => "Reverse charge / odwrotne obciążenie — art. 28b ustawy o VAT",
          "vies_valid"     => true
        )
      end
      let(:order) { create(:order, :succeeded, billing_snapshot: snap) }

      before { stub_send_request_ok(invoice_id: "400", company_id: "500") }

      it "includes the reverse-charge annotation in the XML notes" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml(invoice_id: "400", company_id: "500") }
        svc.create_invoice(order)
        expect(sent_xml).to include("Reverse charge")
      end

      it "uses tax_id_type 'vat_eu' for non-PL EU company" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml(invoice_id: "400", company_id: "500") }
        svc.create_invoice(order)
        expect(sent_xml).to include("<tax_id_type>vat_eu</tax_id_type>")
      end
    end

    # ── 4e: create_invoice — API error response ────────────────────────────────

    context "when wFirma returns an error response" do
      let(:order) { create(:order, :succeeded, billing_snapshot: billing_snapshot_for) }

      before { stub_send_request_error(message: "Invalid credentials") }

      it "returns success: false with the error message" do
        result = svc.create_invoice(order)
        expect(result[:success]).to be false
        expect(result[:error]).to include("Invalid credentials")
      end
    end

    # ── 4f: create_invoice — missing IDs in OK response ───────────────────────

    context "when wFirma returns OK but missing invoice/company IDs" do
      let(:order) { create(:order, :succeeded, billing_snapshot: billing_snapshot_for) }

      before do
        allow(svc).to receive(:send_request).and_return(<<~XML)
          <?xml version="1.0" encoding="UTF-8"?>
          <api>
            <invoices><invoice><id></id><company_detail><id></id></company_detail></invoice></invoices>
            <status><code>OK</code></status>
          </api>
        XML
      end

      it "returns success: false" do
        result = svc.create_invoice(order)
        expect(result[:success]).to be false
        expect(result[:error]).to include("missing")
      end
    end
  end

  # ── 4g: create_correction_invoice ────────────────────────────────────────────

  describe "#create_correction_invoice" do
    before { stub_credentials }

    let(:snap) { billing_snapshot_for }
    let(:order) do
      create(:order, :succeeded,
             billing_snapshot:      snap,
             invoice_id:            "ORIG-123",
             amount_cents:          1900,
             refunded_amount_cents: 1900)
    end

    context "when the original invoice exists and wFirma succeeds" do
      before { stub_send_request_ok(invoice_id: "CORR-456", company_id: "500") }

      it "returns success: true with correction_invoice_id" do
        result = svc.create_correction_invoice(order, 1900)
        expect(result[:success]).to be true
        expect(result[:correction_invoice_id]).to eq("CORR-456")
        expect(result[:company_id]).to eq("500")
      end

      it "includes type 'correction', parent_id, and correction reason in the XML" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml(invoice_id: "CORR-456", company_id: "500") }
        svc.create_correction_invoice(order, 1900)
        expect(sent_xml).to include("<type>correction</type>")
        expect(sent_xml).to include("<parent_id>ORIG-123</parent_id>")
        expect(sent_xml).to include("Zwrot")
      end
    end

    context "when the order has no invoice_id yet" do
      before { order.invoice_id = nil }

      it "returns success: false without calling the API" do
        expect(svc).not_to receive(:send_request)
        result = svc.create_correction_invoice(order, 1900)
        expect(result[:success]).to be false
        expect(result[:error]).to include("invoice_id")
      end
    end
  end

  # ── 4h: download_invoice ──────────────────────────────────────────────────────

  describe "#download_invoice" do
    before { stub_credentials }

    context "when download succeeds" do
      before do
        # download_invoice_pdf is a private method making its own Net::HTTP call.
        # Stub at the private method level to avoid network.
        allow(svc).to receive(:download_invoice_pdf).and_return("%PDF-1.4 fake pdf content")
      end

      it "returns success: true with pdf_content" do
        result = svc.download_invoice("111", "999")
        expect(result[:success]).to be true
        expect(result[:pdf_content]).to eq("%PDF-1.4 fake pdf content")
      end
    end

    context "when invoice_id is blank" do
      it "returns success: false" do
        result = svc.download_invoice(nil, "999")
        expect(result[:success]).to be false
        expect(result[:error]).to include("Invoice ID")
      end
    end

    context "when company_id is blank" do
      it "returns success: false" do
        result = svc.download_invoice("111", nil)
        expect(result[:success]).to be false
        expect(result[:error]).to include("Company ID")
      end
    end

    context "when download raises a StandardError" do
      before do
        allow(svc).to receive(:download_invoice_pdf).and_raise(StandardError, "timeout")
      end

      it "returns success: false without raising" do
        expect { svc.download_invoice("111", "999") }.not_to raise_error
        result = svc.download_invoice("111", "999")
        expect(result[:success]).to be false
        expect(result[:error]).to include("timeout")
      end
    end
  end
end

# ── Section 5: User#has_complete_billing? ──────────────────────────────────────

RSpec.describe User, "#has_complete_billing?" do
  let(:base_attrs) do
    {
      street:      "ul. Testowa 1",
      city:        "Warszawa",
      zip:         "00-001",
      countrycode: "PL",
      buyer_type:  "person"
    }
  end

  subject(:user) { build(:user, **base_attrs) }

  it "returns true for a person buyer with a complete address" do
    expect(user.has_complete_billing?).to be true
  end

  it "returns false when street is missing" do
    user.street = nil
    expect(user.has_complete_billing?).to be false
  end

  it "returns false when city is missing" do
    user.city = nil
    expect(user.has_complete_billing?).to be false
  end

  it "returns false when zip is missing" do
    user.zip = nil
    expect(user.has_complete_billing?).to be false
  end

  it "returns false when countrycode is missing" do
    user.countrycode = nil
    expect(user.has_complete_billing?).to be false
  end

  context "PL company buyer" do
    before do
      user.buyer_type   = "company"
      user.countrycode  = "PL"
      user.company_name = "ACME Sp. z o.o."
      user.nip          = "5261040828"
    end

    it "returns true when company_name and valid PL NIP are present" do
      expect(user.has_complete_billing?).to be true
    end

    it "returns false with an invalid NIP checksum" do
      user.nip = "1234567890"
      expect(user.has_complete_billing?).to be false
    end

    it "returns false when company_name is blank" do
      user.company_name = nil
      expect(user.has_complete_billing?).to be false
    end

    it "returns false when NIP is blank" do
      user.nip = nil
      expect(user.has_complete_billing?).to be false
    end
  end

  context "non-PL EU company buyer" do
    # A valid DE VAT number must NOT be validated against the PL NIP checksum —
    # only presence is required for non-PL companies.
    before do
      user.buyer_type   = "company"
      user.countrycode  = "DE"
      user.company_name = "EU GmbH"
      user.nip          = "DE123456789"
    end

    it "returns true with a non-PL VAT number (no checksum applied)" do
      expect(user.has_complete_billing?).to be true
    end

    it "returns false when company_name is blank" do
      user.company_name = nil
      expect(user.has_complete_billing?).to be false
    end

    it "returns false when VAT number is blank" do
      user.nip = nil
      expect(user.has_complete_billing?).to be false
    end

    it "returns true regardless of PL NIP checksum validity (DE number)" do
      # DE123456789 would fail NipValidator — must not be applied here
      expect(NipValidator).not_to receive(:valid?)
      expect(user.has_complete_billing?).to be true
    end
  end

  context "non-EU company buyer (e.g. US)" do
    before do
      user.buyer_type   = "company"
      user.countrycode  = "US"
      user.company_name = "Acme Inc."
      user.nip          = "12-3456789"
    end

    it "returns true with a non-PL tax ID present" do
      expect(user.has_complete_billing?).to be true
    end

    it "returns false when tax ID is blank" do
      user.nip = nil
      expect(user.has_complete_billing?).to be false
    end
  end
end

# ── Section 6: InvoicingJob ────────────────────────────────────────────────────

RSpec.describe InvoicingJob, type: :job do
  # ViesService must never be called in job specs.
  before do
    allow(ViesService).to receive(:check).and_raise(
      "SPEC SAFETY: ViesService attempted a real call in InvoicingJob spec"
    )
  end

  let(:user)    { create(:user) }
  let(:product) { create(:product, :pro_monthly) }
  let(:order) do
    create(:order, :succeeded,
           user:             user,
           product:          product,
           amount_cents:     1900,
           billing_snapshot: billing_snapshot_for)
  end

  # ── 6a: env-gated — no credentials, job silently skips ────────────────────────

  context "when WFIRMA_* credentials are absent" do
    before do
      # Stub invoicing_enabled? on the job instance.
      # InvoicingJob#invoicing_enabled? checks ENV keys — stub the method directly
      # to avoid ClimateControl dependency.
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(false)
    end

    it "does not call WfirmaService" do
      expect(WfirmaService).not_to receive(:new)
      described_class.new.perform(order.id)
    end

    it "does not raise" do
      expect { described_class.new.perform(order.id) }.not_to raise_error
    end

    it "does not update the order" do
      expect { described_class.new.perform(order.id) }
        .not_to change { order.reload.invoice_id }
    end
  end

  # ── 6b: creates invoice and attaches PDF ──────────────────────────────────────

  context "when credentials are present and wFirma succeeds" do
    let(:fake_svc) { instance_double(WfirmaService) }

    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      allow(WfirmaService).to receive(:new).and_return(fake_svc)
      allow(fake_svc).to receive(:create_invoice).and_return(
        { success: true, invoice_id: "INV-001", company_id: "CO-999" }
      )
      allow(fake_svc).to receive(:download_invoice).and_return(
        { success: true, pdf_content: "%PDF-1.4 fakedata" }
      )
      allow_any_instance_of(ActiveStorage::Attached::One).to receive(:attach)
    end

    it "persists invoice_id and accounting_svc_company_id on the order" do
      described_class.new.perform(order.id)
      order.reload
      expect(order.invoice_id).to eq("INV-001")
      expect(order.accounting_svc_company_id).to eq("CO-999")
    end

    it "calls download_invoice with the invoice_id and company_id" do
      expect(fake_svc).to receive(:download_invoice).with("INV-001", "CO-999")
      described_class.new.perform(order.id)
    end
  end

  # ── 6c: idempotency ───────────────────────────────────────────────────────────

  context "when order already has an invoice_id" do
    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      order.update_columns(invoice_id: "EXISTING-42")
    end

    it "does not call WfirmaService" do
      expect(WfirmaService).not_to receive(:new)
      described_class.new.perform(order.id)
    end
  end

  # ── 6d: wFirma failure raises to trigger retry ────────────────────────────────

  context "when wFirma create_invoice returns success: false" do
    let(:fake_svc) { instance_double(WfirmaService) }

    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      allow(WfirmaService).to receive(:new).and_return(fake_svc)
      allow(fake_svc).to receive(:create_invoice).and_return(
        { success: false, error: "wFirma API error: timeout" }
      )
    end

    it "raises StandardError to trigger retry" do
      expect { described_class.new.perform(order.id) }.to raise_error(StandardError, /timeout/)
    end

    it "does not persist invoice_id" do
      begin; described_class.new.perform(order.id); rescue StandardError; nil; end
      expect(order.reload.invoice_id).to be_nil
    end
  end

  # ── 6e: PDF failure does not raise (avoid duplicate invoice on retry) ─────────

  context "when PDF download fails after a successful invoice creation" do
    let(:fake_svc) { instance_double(WfirmaService) }

    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      allow(WfirmaService).to receive(:new).and_return(fake_svc)
      allow(fake_svc).to receive(:create_invoice).and_return(
        { success: true, invoice_id: "INV-002", company_id: "CO-999" }
      )
      allow(fake_svc).to receive(:download_invoice).and_return(
        { success: false, error: "PDF unavailable" }
      )
    end

    it "persists invoice_id despite PDF failure" do
      described_class.new.perform(order.id)
      expect(order.reload.invoice_id).to eq("INV-002")
    end

    it "does not raise" do
      expect { described_class.new.perform(order.id) }.not_to raise_error
    end
  end

  # ── 6f: with_lock idempotency — two sequential calls create exactly one invoice ─
  #
  # Simulates the critical race: two Solid Queue workers both dequeue the same
  # InvoicingJob.  The second call arrives while the first is inside with_lock;
  # in practice it blocks until the lock releases, then sees invoice_id present
  # and exits without calling wFirma again.
  #
  # We simulate this sequentially (threads with real PG advisory locks are
  # flaky in CI).  The second perform call is made AFTER the first has committed
  # invoice_id, which is exactly what a worker sees after the lock releases.
  # The assertion is that create_invoice is called exactly once total.

  context "with_lock idempotency: two sequential perform calls create one invoice" do
    let(:fake_svc) { instance_double(WfirmaService) }

    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      allow(WfirmaService).to receive(:new).and_return(fake_svc)
      allow(fake_svc).to receive(:create_invoice).and_return(
        { success: true, invoice_id: "INV-LOCK-1", company_id: "CO-999" }
      )
      allow(fake_svc).to receive(:download_invoice).and_return(
        { success: false, error: "skip pdf in this test" }
      )
    end

    it "calls create_invoice exactly once even when perform is called twice" do
      expect(fake_svc).to receive(:create_invoice).exactly(:once)

      described_class.new.perform(order.id)  # first worker — creates invoice
      described_class.new.perform(order.id)  # second worker — should be a no-op
    end

    it "leaves invoice_id set to the value from the first call" do
      described_class.new.perform(order.id)
      described_class.new.perform(order.id)
      expect(order.reload.invoice_id).to eq("INV-LOCK-1")
    end
  end
end

# ── Section 7: RefundInvoicingJob ──────────────────────────────────────────────

RSpec.describe RefundInvoicingJob, type: :job do
  before do
    allow(ViesService).to receive(:check).and_raise(
      "SPEC SAFETY: ViesService attempted a real call in RefundInvoicingJob spec"
    )
  end

  let(:user)    { create(:user) }
  let(:product) { create(:product, :pro_monthly) }
  let(:order) do
    create(:order, :succeeded,
           user:                      user,
           product:                   product,
           amount_cents:              1900,
           refunded_amount_cents:     1900,
           invoice_id:                "INV-001",
           accounting_svc_company_id: "CO-999",
           billing_snapshot:          billing_snapshot_for)
  end

  let(:payment_intent_id) { "pi_test_refund_123" }

  # ── 7a: env-gated ─────────────────────────────────────────────────────────────

  context "when WFIRMA_* credentials are absent" do
    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(false)
    end

    it "does not call WfirmaService and does not raise" do
      expect(WfirmaService).not_to receive(:new)
      expect { described_class.new.perform(order.id, payment_intent_id) }.not_to raise_error
    end
  end

  # ── 7b: nil order_id (untracked charge) ──────────────────────────────────────

  context "when order_id is nil" do
    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
    end

    it "skips gracefully without raising" do
      expect(WfirmaService).not_to receive(:new)
      expect { described_class.new.perform(nil, payment_intent_id) }.not_to raise_error
    end
  end

  # ── 7c: order not found ───────────────────────────────────────────────────────

  context "when order_id refers to a nonexistent order" do
    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
    end

    it "skips without raising" do
      expect(WfirmaService).not_to receive(:new)
      expect { described_class.new.perform(999_999, payment_intent_id) }.not_to raise_error
    end
  end

  # ── 7d: idempotency ───────────────────────────────────────────────────────────

  context "when order already has correction_invoice_id" do
    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      order.update_columns(correction_invoice_id: "CORR-EXIST")
    end

    it "does not call WfirmaService" do
      expect(WfirmaService).not_to receive(:new)
      described_class.new.perform(order.id, payment_intent_id)
    end
  end

  # ── 7e: backoff when original invoice is still pending ───────────────────────

  context "when order.invoice_id is blank (InvoicingJob may still be running)" do
    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      order.update_columns(invoice_id: nil)
    end

    it "re-enqueues itself with BACKOFF_WAIT instead of calling wFirma" do
      expect(WfirmaService).not_to receive(:new)
      configured_job = instance_double(ActiveJob::ConfiguredJob)
      expect(described_class).to receive(:set)
        .with(wait: RefundInvoicingJob::BACKOFF_WAIT)
        .and_return(configured_job)
      allow(configured_job).to receive(:perform_later)
      described_class.new.perform(order.id, payment_intent_id, backoff_attempt: 0)
    end

    it "gives up after MAX_BACKOFF_ATTEMPTS without re-enqueuing" do
      expect(described_class).not_to receive(:set)
      described_class.new.perform(
        order.id, payment_intent_id,
        backoff_attempt: RefundInvoicingJob::MAX_BACKOFF_ATTEMPTS
      )
    end
  end

  # ── 7f: successful correction invoice ────────────────────────────────────────

  context "when credentials are present and wFirma succeeds" do
    let(:fake_svc) { instance_double(WfirmaService) }

    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      allow(WfirmaService).to receive(:new).and_return(fake_svc)
      allow(fake_svc).to receive(:create_correction_invoice).and_return(
        { success: true, correction_invoice_id: "CORR-001", company_id: "CO-999" }
      )
      allow(fake_svc).to receive(:download_invoice).and_return(
        { success: true, pdf_content: "%PDF-1.4 correction" }
      )
      allow_any_instance_of(ActiveStorage::Attached::One).to receive(:attach)
    end

    it "persists correction_invoice_id on the order" do
      described_class.new.perform(order.id, payment_intent_id)
      expect(order.reload.correction_invoice_id).to eq("CORR-001")
    end

    it "calls create_correction_invoice with the order and refunded_amount_cents" do
      expect(fake_svc).to receive(:create_correction_invoice).with(order, 1900)
      described_class.new.perform(order.id, payment_intent_id)
    end
  end

  # ── 7g: wFirma failure raises ─────────────────────────────────────────────────

  context "when wFirma correction returns success: false" do
    let(:fake_svc) { instance_double(WfirmaService) }

    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      allow(WfirmaService).to receive(:new).and_return(fake_svc)
      allow(fake_svc).to receive(:create_correction_invoice).and_return(
        { success: false, error: "wFirma error" }
      )
    end

    it "raises to trigger Solid Queue retry" do
      expect { described_class.new.perform(order.id, payment_intent_id) }
        .to raise_error(StandardError, /wFirma error/)
    end
  end

  # ── 7h: with_lock idempotency — two sequential calls create one correction ──────
  #
  # Same sequential-simulation rationale as InvoicingJob 6f above.
  # The second perform call happens after the first has committed
  # correction_invoice_id; a real second worker would see this after its
  # with_lock wait releases.

  context "with_lock idempotency: two sequential perform calls create one correction invoice" do
    let(:fake_svc) { instance_double(WfirmaService) }

    before do
      allow_any_instance_of(described_class).to receive(:invoicing_enabled?).and_return(true)
      allow(WfirmaService).to receive(:new).and_return(fake_svc)
      allow(fake_svc).to receive(:create_correction_invoice).and_return(
        { success: true, correction_invoice_id: "CORR-LOCK-1", company_id: "CO-999" }
      )
      allow(fake_svc).to receive(:download_invoice).and_return(
        { success: false, error: "skip pdf in this test" }
      )
    end

    it "calls create_correction_invoice exactly once even when perform is called twice" do
      expect(fake_svc).to receive(:create_correction_invoice).exactly(:once)

      described_class.new.perform(order.id, payment_intent_id)  # first worker
      described_class.new.perform(order.id, payment_intent_id)  # second worker — no-op
    end

    it "leaves correction_invoice_id set to the value from the first call" do
      described_class.new.perform(order.id, payment_intent_id)
      described_class.new.perform(order.id, payment_intent_id)
      expect(order.reload.correction_invoice_id).to eq("CORR-LOCK-1")
    end
  end
end

# ── Section 8: PaymentEventHandler — billing snapshot + invoicing triggers ──────

RSpec.describe PaymentEventHandler, "M2 billing snapshot and invoicing" do
  include ActiveJob::TestHelper

  # Prevent any real ViesService call.
  before do
    allow(ViesService).to receive(:check).and_return(
      { valid: true, name: "VIES MOCK", checked_at: Time.current }
    )
    # Prevent any WfirmaService instantiation from reaching real HTTP.
    allow_any_instance_of(WfirmaService).to receive(:send_request).and_raise(
      "SPEC SAFETY: WfirmaService#send_request reached in handler spec"
    )
  end

  let(:user)    { create(:user, countrycode: "PL", buyer_type: "person") }
  let(:product) { create(:product, :pro_monthly) }
  let(:pa) do
    create(:payment_account, user: user, provider: "stripe",
           external_customer_id: "cus_test_snap")
  end

  def checkout_event_data(overrides = {})
    {
      "id"             => "cs_test_#{SecureRandom.hex(4)}",
      "object"         => "checkout.session",
      "mode"           => "payment",
      "payment_status" => "paid",
      "customer"       => pa.external_customer_id,
      "payment_intent" => "pi_test_#{SecureRandom.hex(4)}",
      "subscription"   => nil,
      "amount_total"   => 1900,
      "currency"       => "pln",
      "customer_details" => {
        "address" => {
          "line1"       => "Fallback Street 1",
          "city"        => "Fallback City",
          "postal_code" => "12-345",
          "country"     => "PL"
        }
      },
      "metadata"       => { "product_id" => product.id.to_s, "user_id" => user.id.to_s }
    }.merge(overrides)
  end

  def build_stripe_event(type, data_hash)
    data_obj = double("StripeObject", as_json: data_hash)
    data     = double("StripeEventData", object: data_obj)
    double("StripeEvent", type: type, data: data)
  end

  # Stub wfirma_configured? on a handler instance.
  def stub_wfirma_configured(handler, value)
    allow(handler).to receive(:wfirma_configured?).and_return(value)
  end

  # ── 8a: billing_snapshot populated at checkout ────────────────────────────────

  describe "billing_snapshot on checkout.session.completed" do
    let(:session_data) { checkout_event_data }
    let(:event)        { build_stripe_event("checkout.session.completed", session_data) }

    it "populates billing_snapshot on the created Order" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, false)
      handler.handle

      order = user.orders.last
      expect(order).not_to be_nil
      snap = order.billing_snapshot
      expect(snap).to be_a(Hash)
      expect(snap["buyer"]["buyer_type"]).to eq("person")
      expect(snap["buyer"]["countrycode"]).to eq("PL")
      expect(snap["vat_treatment"]).to eq("pl_standard")
      expect(snap["vat_code"]).to eq("222")
    end

    it "falls back to Stripe customer_details for address when user fields are blank" do
      user.update_columns(street: nil, city: nil, zip: nil)
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, false)
      handler.handle

      snap = user.orders.last.billing_snapshot
      expect(snap["buyer"]["street"]).to eq("Fallback Street 1")
      expect(snap["buyer"]["city"]).to eq("Fallback City")
      expect(snap["buyer"]["zip"]).to eq("12-345")
    end

    context "when Stripe billing country differs from the user profile country" do
      # Regression: users.countrycode has DB default "PL".  A non-PL buyer who
      # never updated their profile would be snapshotted as PL → wrong 23% VAT.
      # The snapshot MUST prefer the Stripe-collected billing country.
      let(:de_session_data) do
        checkout_event_data(
          "customer_details" => {
            "address" => {
              "line1"       => "Hauptstraße 1",
              "city"        => "Berlin",
              "postal_code" => "10115",
              "country"     => "DE"
            }
          }
        )
      end
      let(:de_event) { build_stripe_event("checkout.session.completed", de_session_data) }

      it "uses the Stripe billing country (DE) even when user.countrycode is PL (the DB default)" do
        # user has countrycode: "PL" (set in the outer let)
        expect(user.countrycode).to eq("PL")

        handler = PaymentEventHandler.new(de_event)
        stub_wfirma_configured(handler, false)
        handler.handle

        snap = user.orders.last.billing_snapshot
        expect(snap["buyer"]["countrycode"]).to eq("DE")
      end

      it "falls back to user.countrycode when Stripe omits the billing country" do
        no_country_session = checkout_event_data(
          "customer_details" => { "address" => { "line1" => "Some St", "city" => "Gdańsk",
                                                 "postal_code" => "80-001", "country" => nil } }
        )
        event = build_stripe_event("checkout.session.completed", no_country_session)
        handler = PaymentEventHandler.new(event)
        stub_wfirma_configured(handler, false)
        handler.handle

        snap = user.orders.last.billing_snapshot
        expect(snap["buyer"]["countrycode"]).to eq("PL")
      end
    end
  end

  # ── 8a2: billing_snapshot is immutable on webhook replay ─────────────────────
  #
  # When checkout.session.completed is replayed (Stripe retry after transient
  # failure), find_or_create_order returns the EXISTING order.  The snapshot
  # must not be overwritten — the user may have edited their billing profile
  # between the original event and the replay, and the invoice must reflect
  # the original purchase data.

  describe "billing_snapshot immutability on webhook replay" do
    let(:original_snapshot) do
      billing_snapshot_for(buyer: { "name" => "Original Name", "street" => "Original St 1" })
    end

    let(:existing_order) do
      create(:order, :succeeded,
             user:             user,
             product:          product,
             stripe_checkout_session_id: "cs_replay_test",
             billing_snapshot: original_snapshot)
    end

    let(:session_data) do
      checkout_event_data(
        "id"             => "cs_replay_test",
        "payment_intent" => existing_order.stripe_payment_intent_id
      )
    end
    let(:event) { build_stripe_event("checkout.session.completed", session_data) }

    before do
      existing_order  # ensure order exists before the replay
      # Simulate user editing their name after the original purchase.
      user.update_columns(name: "New Name After Edit")
    end

    it "does not overwrite billing_snapshot when the order already has one" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, false)
      handler.handle

      snap = existing_order.reload.billing_snapshot
      # Snapshot must reflect the original capture, not the post-edit user name.
      expect(snap["buyer"]["name"]).to eq("Original Name")
    end

    it "does not call build_billing_snapshot on replay" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, false)
      expect(handler).not_to receive(:build_billing_snapshot)
      handler.handle
    end
  end

  # ── 8b: snapshot captures VIES result for EU company buyer ───────────────────

  describe "VIES result embedded in snapshot for EU company" do
    let(:eu_user) do
      create(:user, buyer_type: "company", company_name: "EU GmbH",
             nip: "DE123456789", countrycode: "DE",
             street: "Hauptstr 1", city: "Berlin", zip: "10115")
    end
    let(:eu_pa) do
      create(:payment_account, user: eu_user, provider: "stripe",
             external_customer_id: "cus_eu_snap")
    end
    let(:session_data) do
      checkout_event_data(
        "customer"         => eu_pa.external_customer_id,
        "metadata"         => { "product_id" => product.id.to_s, "user_id" => eu_user.id.to_s },
        # Supply the correct DE billing country from Stripe so the countrycode
        # priority (Stripe > user profile) resolves to DE, not the PL fixture default.
        "customer_details" => {
          "address" => { "line1" => "Hauptstr 1", "city" => "Berlin",
                         "postal_code" => "10115", "country" => "DE" }
        }
      )
    end
    let(:event) { build_stripe_event("checkout.session.completed", session_data) }

    context "when wFirma is configured (live_vies: true)" do
      before do
        allow(ViesService).to receive(:check).and_return(
          { valid: true, name: "EU GMBH", checked_at: Time.current }
        )
      end

      it "sets vat_treatment to eu_reverse_charge and vies_valid: true" do
        handler = PaymentEventHandler.new(event)
        stub_wfirma_configured(handler, true)
        handler.handle

        order = eu_user.orders.last
        expect(order.billing_snapshot["vat_treatment"]).to eq("eu_reverse_charge")
        expect(order.billing_snapshot["vies_valid"]).to be true
      end
    end

    context "when wFirma is NOT configured (live_vies: false) — regression: no VIES call" do
      # With WFIRMA_* keys blank, ViesService.check must never be called.
      # EU company gets the conservative pl_standard fallback without network access.
      it "does not call ViesService.check" do
        expect(ViesService).not_to receive(:check)
        handler = PaymentEventHandler.new(event)
        stub_wfirma_configured(handler, false)
        handler.handle
      end

      it "stores pl_standard conservative fallback with vies_valid: nil" do
        handler = PaymentEventHandler.new(event)
        stub_wfirma_configured(handler, false)
        handler.handle

        snap = eu_user.orders.last.billing_snapshot
        expect(snap["vat_treatment"]).to eq("pl_standard")
        expect(snap["vies_valid"]).to be_nil
      end
    end
  end

  # ── 8c: InvoicingJob enqueuing gate ──────────────────────────────────────────

  describe "InvoicingJob gate" do
    let(:session_data) { checkout_event_data }
    let(:event)        { build_stripe_event("checkout.session.completed", session_data) }

    it "does NOT enqueue InvoicingJob when wfirma_configured? is false" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, false)
      expect { handler.handle }.not_to have_enqueued_job(InvoicingJob)
    end

    it "enqueues InvoicingJob when wfirma_configured? is true" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, true)
      expect { handler.handle }.to have_enqueued_job(InvoicingJob)
    end
  end

  # ── 8d: RefundInvoicingJob on charge.refunded ─────────────────────────────────

  describe "RefundInvoicingJob on charge.refunded" do
    let(:order) do
      create(:order, :succeeded,
             user:                     user,
             product:                  product,
             stripe_payment_intent_id: "pi_charge_123",
             billing_snapshot:         billing_snapshot_for)
    end

    let(:charge_data) do
      {
        "id"             => "ch_test_123",
        "customer"       => pa.external_customer_id,
        "payment_intent" => "pi_charge_123",
        "amount_refunded" => 1900
      }
    end
    let(:event) { build_stripe_event("charge.refunded", charge_data) }

    before { order }

    context "when wfirma_configured? is true" do
      it "enqueues RefundInvoicingJob with order_id and payment_intent" do
        handler = PaymentEventHandler.new(event)
        stub_wfirma_configured(handler, true)
        expect { handler.handle }
          .to have_enqueued_job(RefundInvoicingJob)
          .with(order.id, "pi_charge_123")
      end

      it "marks the order as refunded with correct amount" do
        handler = PaymentEventHandler.new(event)
        stub_wfirma_configured(handler, true)
        handler.handle
        expect(order.reload.status).to eq("refunded")
        expect(order.reload.refunded_amount_cents).to eq(1900)
      end
    end

    context "when wfirma_configured? is false" do
      it "does not enqueue RefundInvoicingJob" do
        handler = PaymentEventHandler.new(event)
        stub_wfirma_configured(handler, false)
        expect { handler.handle }.not_to have_enqueued_job(RefundInvoicingJob)
      end
    end
  end

  # ── 8e: RefundInvoicingJob enqueued even when no order found ──────────────────

  describe "RefundInvoicingJob with untracked charge" do
    let(:charge_data) do
      {
        "id"             => "ch_untracked_999",
        "customer"       => pa.external_customer_id,
        "payment_intent" => "pi_untracked_999",
        "amount_refunded" => 500
      }
    end
    let(:event) { build_stripe_event("charge.refunded", charge_data) }

    it "enqueues RefundInvoicingJob with nil order_id" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, true)
      expect { handler.handle }
        .to have_enqueued_job(RefundInvoicingJob)
        .with(nil, "pi_untracked_999")
    end
  end

  # ── 8f: partial-refund alert — second refund after correction already issued ───
  #
  # Product decision: issue exactly ONE automatic correction on the first refund.
  # When a NEW charge.refunded arrives with a higher cumulative amount_refunded
  # on an order that already has correction_invoice_id set, the handler must:
  #   1. LOG a loud [MANUAL CORRECTION REQUIRED] error (never silently skip).
  #   2. Still update refunded_amount_cents to the new cumulative for audit trail.
  #   3. NOT enqueue a second RefundInvoicingJob.

  describe "partial-refund alert: second refund after correction already issued" do
    let(:order) do
      create(:order, :succeeded,
             user:                      user,
             product:                   product,
             stripe_payment_intent_id:  "pi_partial_refund",
             invoice_id:                "INV-PARTIAL",
             correction_invoice_id:     "CORR-PARTIAL",
             refunded_amount_cents:     950,
             billing_snapshot:          billing_snapshot_for)
    end

    # Second partial refund: cumulative amount_refunded grew from 950 to 1900.
    let(:charge_data) do
      {
        "id"              => "ch_partial_2",
        "customer"        => pa.external_customer_id,
        "payment_intent"  => "pi_partial_refund",
        "amount_refunded" => 1900
      }
    end
    let(:event) { build_stripe_event("charge.refunded", charge_data) }

    before { order }

    it "logs a [MANUAL CORRECTION REQUIRED] error" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, true)

      expect(Rails.logger).to receive(:error).with(/MANUAL CORRECTION REQUIRED/)
      handler.handle
    end

    it "does NOT enqueue a second RefundInvoicingJob" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, true)

      expect { handler.handle }.not_to have_enqueued_job(RefundInvoicingJob)
    end

    it "still updates refunded_amount_cents to the new cumulative for audit trail" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, true)
      handler.handle

      expect(order.reload.refunded_amount_cents).to eq(1900)
    end

    it "includes both correction_invoice_id and the old/new amounts in the log message" do
      handler = PaymentEventHandler.new(event)
      stub_wfirma_configured(handler, true)

      expect(Rails.logger).to receive(:error).with(
        a_string_including("CORR-PARTIAL").and(including("950")).and(including("1900"))
      )
      handler.handle
    end

    context "when the cumulative amount has NOT increased (duplicate Stripe delivery)" do
      # Same cumulative value — this is a Stripe retry, not a new partial refund.
      let(:charge_data) do
        {
          "id"              => "ch_partial_dup",
          "customer"        => pa.external_customer_id,
          "payment_intent"  => "pi_partial_refund",
          "amount_refunded" => 950
        }
      end

      it "does not log a MANUAL CORRECTION REQUIRED error" do
        handler = PaymentEventHandler.new(event)
        stub_wfirma_configured(handler, true)

        expect(Rails.logger).not_to receive(:error).with(/MANUAL CORRECTION REQUIRED/)
        handler.handle
      end

      it "does not enqueue RefundInvoicingJob (correction already done)" do
        handler = PaymentEventHandler.new(event)
        stub_wfirma_configured(handler, true)

        expect { handler.handle }.not_to have_enqueued_job(RefundInvoicingJob)
      end
    end
  end
end

# ── Section 9: FIX-3 regression — company_name completeness + contractor XML name ─
#
# has_complete_billing? must reject blank/nil/whitespace company_name.
# WfirmaService must use company_name (not personal name) in contractor <name>.
# These specs are labelled FIX-3 so a future regression is immediately identifiable.

RSpec.describe "FIX-3: company_name completeness and contractor <name> in XML" do
  # ── 9a: has_complete_billing? rejects all blank forms of company_name ──────────

  describe User, "#has_complete_billing? — FIX-3 company_name guard" do
    let(:base) do
      build(:user,
            buyer_type:   "company",
            countrycode:  "PL",
            company_name: "ACME Sp. z o.o.",
            nip:          "5261040828",
            street:       "ul. Testowa 1",
            city:         "Warszawa",
            zip:          "00-001")
    end

    it "returns true for a fully-filled PL company buyer" do
      expect(base.has_complete_billing?).to be true
    end

    it "returns false when company_name is nil" do
      base.company_name = nil
      expect(base.has_complete_billing?).to be false
    end

    it "returns false when company_name is an empty string" do
      base.company_name = ""
      expect(base.has_complete_billing?).to be false
    end

    it "returns false when company_name is whitespace only" do
      base.company_name = "   "
      expect(base.has_complete_billing?).to be false
    end

    it "returns false for a non-PL EU company with blank company_name" do
      base.countrycode  = "DE"
      base.nip          = "DE123456789"
      base.company_name = nil
      expect(base.has_complete_billing?).to be false
    end
  end

  # ── 9b: WfirmaService XML uses company_name in <name>, not personal name ───────
  #
  # build_contractor must emit <name>company_name</name> for company buyers,
  # never the buyer's personal name.  This is the direct FIX-3 regression guard.

  describe WfirmaService, "FIX-3 contractor <name> in invoice XML" do
    before do
      allow(Net::HTTP).to receive(:new).and_raise(
        "SPEC SAFETY: WfirmaService attempted a real HTTP call — stub send_request"
      )
      allow(ViesService).to receive(:check).and_return(
        { valid: true, name: "MOCKED", checked_at: Time.current }
      )
    end

    let(:svc) { described_class.new }

    before { allow(svc).to receive(:credentials_present?).and_return(true) }

    let(:snap) do
      billing_snapshot_for(
        buyer_type: "company", countrycode: "PL",
        buyer: {
          "name"         => "Jan Kowalski",
          "company_name" => "ACME Sp. z o.o.",
          "nip"          => "5261040828"
        }
      )
    end
    let(:order) { create(:order, :succeeded, billing_snapshot: snap) }

    it "uses company_name in contractor <name>, not the personal name" do
      sent_xml = nil
      allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml }
      svc.create_invoice(order)
      expect(sent_xml).to include("<name>ACME Sp. z o.o.</name>")
      expect(sent_xml).not_to include("<name>Jan Kowalski</name>")
    end

    context "when company_name is blank (defensive — model guard must prevent this)" do
      let(:snap_blank) do
        billing_snapshot_for(
          buyer_type: "company", countrycode: "PL",
          buyer: {
            "name"         => "Jan Kowalski",
            "company_name" => "",
            "nip"          => "5261040828"
          }
        )
      end
      let(:order_blank) { create(:order, :succeeded, billing_snapshot: snap_blank) }

      it "does not emit an empty <name> node (falls back to personal name)" do
        sent_xml = nil
        allow(svc).to receive(:send_request) { |_ep, xml| sent_xml = xml; wfirma_ok_xml }
        svc.create_invoice(order_blank)
        expect(sent_xml).not_to match(/<name>\s*<\/name>/)
      end
    end
  end

  # ── 9c: PaymentService.create_checkout_session company guard ──────────────────
  #
  # The checkout guard must use has_complete_billing? so non-PL EU company
  # buyers (valid DE VAT but no PL NIP) can reach Stripe, and incomplete
  # company profiles (missing company_name / address) are blocked.

  describe PaymentService, ".create_checkout_session — FIX-3 company guard" do
    let(:product) { create(:product, :pro_monthly) }

    let(:complete_pl_company) do
      build(:user,
            buyer_type:   "company",
            countrycode:  "PL",
            company_name: "ACME Sp. z o.o.",
            nip:          "5261040828",
            street:       "ul. Testowa 1",
            city:         "Warszawa",
            zip:          "00-001")
    end

    let(:complete_de_company) do
      build(:user,
            buyer_type:   "company",
            countrycode:  "DE",
            company_name: "EU GmbH",
            nip:          "DE123456789",
            street:       "Hauptstr. 1",
            city:         "Berlin",
            zip:          "10115")
    end

    let(:incomplete_company_no_name) do
      build(:user,
            buyer_type:   "company",
            countrycode:  "PL",
            company_name: nil,
            nip:          "5261040828",
            street:       "ul. Testowa 1",
            city:         "Warszawa",
            zip:          "00-001")
    end

    let(:incomplete_company_no_nip) do
      build(:user,
            buyer_type:   "company",
            countrycode:  "PL",
            company_name: "Missing NIP Co.",
            nip:          nil,
            street:       "ul. Testowa 1",
            city:         "Warszawa",
            zip:          "00-001")
    end

    let(:incomplete_company_bad_nip) do
      build(:user,
            buyer_type:   "company",
            countrycode:  "PL",
            company_name: "Bad NIP Co.",
            nip:          "1234567890",
            street:       "ul. Testowa 1",
            city:         "Warszawa",
            zip:          "00-001")
    end

    before do
      # Stub Stripe — we only care about the guard logic, not the API call.
      allow(Stripe::Checkout::Session).to receive(:create).and_return(
        double("StripeSession", url: "https://checkout.stripe.com/pay/test")
      )
      allow(PaymentService).to receive(:find_or_create_payment_account).and_return(
        double("PaymentAccount", external_customer_id: "cus_test")
      )
    end

    it "raises InvalidProductError when product is inactive" do
      inactive = build(:product, active: false)
      expect { PaymentService.create_checkout_session(complete_pl_company, inactive) }
        .to raise_error(PaymentService::InvalidProductError, /not found or inactive/)
    end

    it "allows a complete PL company with a valid NIP through to Stripe" do
      expect { PaymentService.create_checkout_session(complete_pl_company, product) }
        .not_to raise_error
    end

    it "allows a complete non-PL EU company (DE VAT, no PL NIP) through to Stripe" do
      # Pre-FIX-3 this would have raised because NipValidator.valid?("DE123456789") = false.
      expect { PaymentService.create_checkout_session(complete_de_company, product) }
        .not_to raise_error
    end

    it "raises InvalidProductError for a company missing company_name" do
      expect { PaymentService.create_checkout_session(incomplete_company_no_name, product) }
        .to raise_error(PaymentService::InvalidProductError, /incomplete/)
    end

    it "raises InvalidProductError for a PL company missing NIP" do
      expect { PaymentService.create_checkout_session(incomplete_company_no_nip, product) }
        .to raise_error(PaymentService::InvalidProductError, /incomplete/)
    end

    it "raises InvalidProductError for a PL company with an invalid NIP checksum" do
      expect { PaymentService.create_checkout_session(incomplete_company_bad_nip, product) }
        .to raise_error(PaymentService::InvalidProductError, /incomplete/)
    end

    it "does not run the company guard for a person buyer" do
      person = build(:user, buyer_type: "person", countrycode: "PL",
                     street: "ul. A 1", city: "Kraków", zip: "30-001")
      # Person buyers are never checked — guard must not fire even with blank nip
      expect { PaymentService.create_checkout_session(person, product) }
        .not_to raise_error
    end
  end
end
