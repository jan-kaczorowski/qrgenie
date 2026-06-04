module Runtime
  class BaseController < ActionController::Base
    protect_from_forgery with: :null_session
    helper BrandHelper

    private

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

    # Very minimal IP→country mapping (best-effort stub).
    # Real geo would use a MaxMind DB or similar.
    def parse_country
      ip = request.remote_ip.to_s
      # RFC1918 private ranges → return nil (dev environment)
      return nil if ip =~ /\A(10\.|172\.(1[6-9]|2[0-9]|3[01])\.|192\.168\.|127\.|::1)/
      nil # In production, integrate a geo IP service
    end
  end
end
