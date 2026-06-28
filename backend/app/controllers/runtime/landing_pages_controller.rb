module Runtime
  class LandingPagesController < BaseController
    def show
      @landing_page = LandingPage.find_by!(slug: params[:slug])
      @data = (@landing_page.data || {}).with_indifferent_access

      # Override locale to the page's configured language (clamp to available)
      if @landing_page.language.present?
        page_locale = @landing_page.language.to_sym
        I18n.locale = I18n.available_locales.include?(page_locale) ? page_locale : I18n.default_locale
      end

      # Log a scan if there's a linked QR code
      qr = QrCode.find_by(landing_page_id: @landing_page.id)
      log_scan(qr) if qr

      # Region-aware scan-to-pay payload for the payment template.
      @pay_payload = QrPayloadEncoder.encode("payment", @data) if @landing_page.template == "payment"

      render template_name, layout: "landing_page"
    rescue ActiveRecord::RecordNotFound
      render plain: t("qrgenie.errors.page_not_found"), status: :not_found
    end

    def vcf
      @landing_page = LandingPage.find_by!(slug: params[:slug], template: "vcard")
      @data = (@landing_page.data || {}).with_indifferent_access

      vcf_content = build_vcf
      send_data vcf_content,
                filename: "#{@data[:name]&.parameterize || "contact"}.vcf",
                type: "text/vcard",
                disposition: "attachment"
    rescue ActiveRecord::RecordNotFound
      render plain: t("qrgenie.errors.vcard_not_found"), status: :not_found
    end

    private

    def template_name
      "runtime/landing_pages/#{@landing_page.template}"
    end

    def build_vcf
      d = @data
      lines = [
        "BEGIN:VCARD",
        "VERSION:3.0",
        ("FN:#{d[:name]}" if d[:name]),
        ("N:#{d[:name]}" if d[:name]),
        ("ORG:#{d[:company]}" if d[:company]),
        ("TITLE:#{d[:role]}" if d[:role]),
        ("TEL;TYPE=CELL:#{d[:phone]}" if d[:phone]),
        ("EMAIL:#{d[:email]}" if d[:email]),
        ("URL:#{d[:website]}" if d[:website]),
        ("ADR:;;#{d[:address]};;;;" if d[:address]),
        "END:VCARD"
      ]
      lines.compact.join("\r\n")
    end
  end
end
