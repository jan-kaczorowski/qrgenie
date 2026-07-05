module Runtime
  class BaseController < ActionController::Base
    protect_from_forgery with: :null_session

    before_action :set_locale

    # Expose the configurable brand name/domain to the runtime views
    # (/r paused page, /p hosted landing pages) without depending on a helper
    # module being autoloaded in this api_only app.
    helper_method :brand_name, :brand_domain, :region, :region_pl?, :default_currency

    def brand_name
      Rails.application.config.x.brand_name
    end

    def brand_domain
      Rails.application.config.x.brand_domain
    end

    def region
      Rails.application.config.x.region.to_s.upcase
    end

    def region_pl?
      region != "EU"
    end

    # Fallback payment currency, derived from the active locale (a hosted page
    # renders in its own `language`). Polish → PLN, otherwise EUR. Pages created
    # via the editor already carry an explicit `currency`; this covers the rest.
    def default_currency
      I18n.locale.to_s == "pl" ? "PLN" : "EUR"
    end

    private

    def set_locale
      locale = if params[:lang].present?
        requested = params[:lang].to_sym
        I18n.available_locales.include?(requested) ? requested : I18n.default_locale
      else
        I18n.default_locale
      end
      I18n.locale = locale
    end

    def log_scan(qr_code)
      ua = request.user_agent.to_s
      device_type = parse_device_type(ua)
      os = parse_os(ua)
      country = parse_country
      city = nil

      qr_code.scans.create!(
        scanned_at: Time.current,
        device_type: device_type,
        os: os,
        country: country,
        city: city,
        referrer: request.referer
      )

      qr_code.increment!(:scan_count)
      qr_code.update_column(:last_scan_at, Time.current)
    end

    def parse_device_type(ua)
      if ua =~ /(?:iPad|tablet|Kindle|PlayBook|Silk|Android(?!.*Mobile))/i
        "tablet"
      elsif ua =~ /(?:iPhone|iPod|Android.*Mobile|BlackBerry|IEMobile|Opera Mini|Windows Phone)/i
        "mobile"
      else
        "desktop"
      end
    end

    def parse_os(ua)
      if ua =~ /iPhone|iPad|iPod/i then "iOS"
      elsif ua =~ /Android/i then "Android"
      elsif ua =~ /Windows/i then "Windows"
      elsif ua =~ /Mac OS X/i then "macOS"
      elsif ua =~ /Linux/i then "Linux"
      else "Unknown"
      end
    end

    # Resolve the visitor's country from their IP via the offline GeoIp database
    # (private/loopback IPs and a missing DB both yield nil). request.remote_ip
    # already unwraps X-Forwarded-For from trusted proxies, so it's the real
    # client behind the Miget/Kamal load balancer.
    def parse_country
      GeoIp.country_for(request.remote_ip)
    end
  end
end
