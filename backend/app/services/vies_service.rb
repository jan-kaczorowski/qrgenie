# frozen_string_literal: true

require "net/http"
require "uri"

# ViesService
# ===========
# Validates EU VAT numbers against the EU VIES (VAT Information Exchange
# System) SOAP web service using Ruby's built-in net/http (no gem dependency).
#
# Usage:
#   result = ViesService.check("PL5261040828", "PL")
#   # => { valid: true, name: "SOME COMPANY SP. Z O.O.", checked_at: <Time> }
#
#   result = ViesService.check("DE000000000", "DE")
#   # => { valid: false, name: nil, checked_at: <Time> }
#
# Contract:
#  - Never raises — network/HTTP errors → { valid: false, name: nil, ... }
#    and log a warning.  Callers MUST handle valid: false gracefully (fall back
#    to conservative VAT treatment, not block the sale).
#  - Results are cached in Rails.cache for CACHE_TTL to avoid hammering VIES.
#    Cache key: "vies:<country>:<number>".
#  - vat_number may include the country prefix — it is stripped before the call.
class ViesService
  ENDPOINT   = URI("https://ec.europa.eu/taxation_customs/vies/services/checkVatService")
  CACHE_TTL  = 24.hours
  OPEN_TIMEOUT  = 5
  READ_TIMEOUT  = 10
  EMPTY_RESULT  = { valid: false, name: nil }.freeze
  private_constant :ENDPOINT, :CACHE_TTL, :OPEN_TIMEOUT, :READ_TIMEOUT, :EMPTY_RESULT

  # Check a VAT number against VIES.
  #
  # @param vat_number [String]  VAT number, with or without country prefix
  # @param country    [String]  ISO 3166-1 alpha-2 country code (e.g. "DE")
  # @return [Hash]  { valid: Boolean, name: String|nil, checked_at: Time }
  #
  # Never raises.  Cache backend outages, unexpected exceptions, and network
  # errors all degrade to { valid: false, name: nil, checked_at: } so that
  # callers (VatTreatment.for) can fall back to the conservative pl_standard
  # treatment without breaking webhook processing.
  def self.check(vat_number, country)
    country = country.to_s.upcase.strip
    number  = strip_country_prefix(vat_number.to_s.upcase.gsub(/\s/, ""), country)
    cache_key = "vies:#{country}:#{number}"

    cached = Rails.cache.read(cache_key)
    return cached if cached

    result = fetch_from_vies(country, number)

    # Best-effort cache write — a write failure must not prevent returning
    # the valid result that was just fetched from VIES.
    begin
      Rails.cache.write(cache_key, result, expires_in: CACHE_TTL)
    rescue StandardError => e
      Rails.logger.warn "[ViesService] Cache write failed for #{cache_key}: #{e.class} — #{e.message}"
    end

    result
  rescue StandardError => e
    # Catches cache read failures, argument errors, or any unexpected exception
    # so the "never raises" contract is upheld even if the cache backend is down.
    Rails.logger.warn "[ViesService] Unexpected error in check(#{country}/#{number}): #{e.class} — #{e.message}"
    EMPTY_RESULT.merge(checked_at: Time.current)
  end

  # -- Private class methods ---------------------------------------------------

  SOAP_ENVELOPE = <<~XML.freeze
    <?xml version="1.0" encoding="UTF-8"?>
    <soapenv:Envelope
        xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/"
        xmlns:urn="urn:ec.europa.eu:taxud:vies:services:checkVat:types">
      <soapenv:Header/>
      <soapenv:Body>
        <urn:checkVat>
          <urn:countryCode>%<country>s</urn:countryCode>
          <urn:vatNumber>%<number>s</urn:vatNumber>
        </urn:checkVat>
      </soapenv:Body>
    </soapenv:Envelope>
  XML

  def self.fetch_from_vies(country, number)
    body = format(SOAP_ENVELOPE, country: country, number: number)

    http = Net::HTTP.new(ENDPOINT.host, ENDPOINT.port)
    http.use_ssl      = true
    http.open_timeout = OPEN_TIMEOUT
    http.read_timeout = READ_TIMEOUT

    request = Net::HTTP::Post.new(ENDPOINT.path)
    request["Content-Type"] = "text/xml;charset=UTF-8"
    request["SOAPAction"]   = ""
    request.body = body

    response = http.request(request)

    unless response.is_a?(Net::HTTPSuccess)
      Rails.logger.warn "[ViesService] HTTP #{response.code} from VIES for #{country}/#{number}"
      return EMPTY_RESULT.merge(checked_at: Time.current)
    end

    parse_vies_response(response.body, country, number)
  rescue Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNREFUSED,
         Errno::EHOSTUNREACH, SocketError, OpenSSL::SSL::SSLError => e
    Rails.logger.warn "[ViesService] Network error for #{country}/#{number}: #{e.class} — #{e.message}"
    EMPTY_RESULT.merge(checked_at: Time.current)
  end
  private_class_method :fetch_from_vies

  # Parse the VIES SOAP response XML.  The service returns:
  #   <valid>true</valid> or <valid>false</valid>
  #   <name>COMPANY NAME</name> (may be "---" when unavailable)
  def self.parse_vies_response(xml_body, country, number)
    valid_match = xml_body.match(/<valid>(true|false)<\/valid>/i)
    name_match  = xml_body.match(/<name>(.*?)<\/name>/i)

    valid = valid_match && valid_match[1].casecmp("true").zero?
    name  = name_match && name_match[1].strip
    name  = nil if name.blank? || name == "---"

    { valid: valid == true, name: name, checked_at: Time.current }
  rescue StandardError => e
    Rails.logger.warn "[ViesService] Failed to parse VIES response for #{country}/#{number}: #{e.message}"
    EMPTY_RESULT.merge(checked_at: Time.current)
  end
  private_class_method :parse_vies_response

  # Strip country prefix if the caller included it (e.g. "DE123" → "123").
  def self.strip_country_prefix(number, country)
    number.start_with?(country) ? number[country.length..] : number
  end
  private_class_method :strip_country_prefix
end
