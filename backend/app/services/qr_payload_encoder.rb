# Encodes per-type content into the string that the QR matrix should encode.
# Mirrors the TypeScript encodeValue() in frontend/src/lib/qr/schema.ts exactly.
module QrPayloadEncoder
  def self.encode(qr_type, content)
    c = (content || {}).transform_keys(&:to_s)

    case qr_type.to_s
    when "url"
      c["url"].to_s
    when "pdf"
      c["file_url"].presence || c["title"].to_s
    when "menu"
      c["url"].to_s
    when "vcard"
      vcard(c)
    when "wifi"
      wifi(c)
    when "whatsapp"
      whatsapp(c)
    when "event"
      vevent(c)
    when "links"
      c["links"].presence || c["title"].to_s
    when "payment"
      # Region-aware: PL → Polish ZBP bank-transfer QR; EU → SEPA/EPC.
      region_pl? ? zbp_payment(c) : epc_payment(c)
    when "text"
      c["text"].to_s
    else
      ""
    end
  end

  private

  def self.vcard(c)
    full_name = c["name"].to_s.strip
    last, first = vcard_name_parts(c, full_name)
    lines = [
      "BEGIN:VCARD",
      "VERSION:3.0",
      ((last.present? || first.present?) ? "N:#{last};#{first};;;" : nil),
      (full_name.present? ? "FN:#{full_name}" : nil),
      (c["company"].present? ? "ORG:#{c["company"]}" : nil),
      (c["role"].present? ? "TITLE:#{c["role"]}" : nil),
      (c["phone"].present? ? "TEL;TYPE=CELL:#{c["phone"]}" : nil),
      (c["email"].present? ? "EMAIL:#{c["email"]}" : nil),
      (c["website"].present? ? "URL:#{c["website"]}" : nil),
      (c["address"].present? ? "ADR:;;#{c["address"]};;;;" : nil),
      "END:VCARD"
    ]
    lines.compact.join("\n")
  end

  # Resolve vCard N-field (family;given) from explicit first/last fields when
  # present, otherwise split the full name on the last space.
  def self.vcard_name_parts(c, full_name)
    first = c["first_name"].to_s.strip
    last  = c["last_name"].to_s.strip
    return [last, first] if first.present? || last.present?
    return ["", ""] if full_name.blank?

    if full_name.include?(" ")
      idx    = full_name.rindex(" ")
      given  = full_name[0...idx].strip
      family = full_name[(idx + 1)..].strip
      [family, given]
    else
      ["", full_name]
    end
  end

  def self.wifi(c)
    sec = c["security"] == "nopass" ? "nopass" : (c["security"].presence || "WPA2")
    esc = ->(v) { (v || "").gsub(/([\\;,:"'])/, '\\\\\1') }
    pass = sec == "nopass" ? "" : esc.call(c["password"])
    "WIFI:T:#{sec};S:#{esc.call(c["ssid"])};P:#{pass};;"
  end

  def self.whatsapp(c)
    phone_digits = (c["phone"] || "").gsub(/[^\d+]/, "").delete_prefix("+")
    msg = c["message"].present? ? "?text=#{CGI.escape(c["message"])}" : ""
    "https://wa.me/#{phone_digits}#{msg}"
  end

  def self.vevent(c)
    dt = ->(s) { (s || "").gsub(/[-:]/, "").gsub(" ", "T") }
    lines = [
      "BEGIN:VEVENT",
      "SUMMARY:#{c["title"]}",
      (c["starts_at"].present? ? "DTSTART:#{dt.call(c["starts_at"])}00" : nil),
      (c["ends_at"].present? ? "DTEND:#{dt.call(c["ends_at"])}00" : nil),
      (c["location"].present? ? "LOCATION:#{c["location"]}" : nil),
      (c["registration_url"].present? ? "URL:#{c["registration_url"]}" : nil),
      "END:VEVENT"
    ]
    lines.compact.join("\n")
  end

  # SEPA EPC069-12 BCD string for bank-transfer QR (EU/SEPA banking apps).
  def self.epc_payment(c)
    amount = c["amount"].present? ? "EUR#{format("%.2f", c["amount"].to_f)}" : ""
    [
      "BCD",
      "002",
      "1",
      "SCT",
      "",                                # BIC (optional in v002)
      (c["payee"] || "")[0, 70],
      (c["iban"] || "").gsub(/\s/, ""),
      amount,
      "",                               # Purpose (optional)
      (c["reference"] || "")[0, 35]     # Remittance info (structured)
    ].join("\n")
  end

  # Polish ZBP 2D bank-transfer string (recognised by PL banking apps). Mirrors
  # frontend zbpPayment(). 9 pipe-delimited fields per the ZBP recommendation:
  # NIP | country | NRB(26) | amount(grosze,≥6) | name(≤20) | title(≤32) | r1 | r2 | r3
  def self.zbp_payment(c)
    nrb = (c["iban"].presence || c["account"].to_s)
            .gsub(/\s/, "")
            .sub(/\A[A-Za-z]{2}/, "")[0, 26]
    grosze = c["amount"].present? ? (c["amount"].to_f * 100).round : 0
    amount = format("%06d", grosze)
    nip = (c["nip"] || "").gsub(/\D/, "")
    name = (c["payee"] || "").strip[0, 20].to_s
    title = (c["reference"].presence || c["title"].to_s).strip[0, 32].to_s
    [nip, "PL", nrb, amount, name, title, "", "", ""].join("|")
  end

  def self.region_pl?
    Rails.application.config.x.region.to_s.upcase != "EU"
  end
end
