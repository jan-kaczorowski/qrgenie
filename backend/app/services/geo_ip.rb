# Offline IP→country resolver backed by a local MaxMind-format .mmdb database
# (we ship the free DB-IP Lite build — run `rails geoip:fetch`). Returns the
# English country name (e.g. "France") to match the analytics UI, or nil when
# the IP is private/unknown or the database isn't present. Lookups are a fast,
# in-memory binary-tree read, so they're safe to do synchronously on the scan
# request without slowing the redirect.
module GeoIp
  PRIVATE_IP = /\A(10\.|172\.(1[6-9]|2[0-9]|3[01])\.|192\.168\.|127\.|::1|fc00:|fe80:)/

  class << self
    # Country name for an IP string, or nil. Never raises.
    def country_for(ip)
      ip = ip.to_s
      return nil if ip.empty? || ip.match?(PRIVATE_IP)
      return nil unless db

      record = db.lookup(ip)
      return nil unless record&.found?

      name = record.country.name # English name from the DB
      name.presence
    rescue StandardError => e
      Rails.logger.warn("[GeoIp] lookup failed for #{ip}: #{e.class}: #{e.message}")
      nil
    end

    # Whether a database is loaded (useful for diagnostics).
    def available?
      !db.nil?
    end

    def reset!
      @db = nil
      @loaded = false
    end

    private

    def db
      return @db if @loaded
      @loaded = true
      path = ENV.fetch("GEOIP_DB_PATH", Rails.root.join("db/geoip/dbip-country-lite.mmdb").to_s)
      @db =
        if File.exist?(path)
          MaxMindDB.new(path)
        else
          Rails.logger.info("[GeoIp] no database at #{path} — country geolocation disabled (run `rails geoip:fetch`)")
          nil
        end
    rescue StandardError => e
      Rails.logger.warn("[GeoIp] failed to load #{path}: #{e.class}: #{e.message}")
      @db = nil
    end
  end
end
