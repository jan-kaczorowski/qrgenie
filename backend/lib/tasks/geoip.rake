require "open-uri"
require "zlib"
require "fileutils"

namespace :geoip do
  desc "Download the free DB-IP IP-to-Country Lite database (.mmdb) for scan geolocation"
  task :fetch do
    dest = ENV.fetch("GEOIP_DB_PATH", Rails.root.join("db/geoip/dbip-country-lite.mmdb").to_s)
    FileUtils.mkdir_p(File.dirname(dest))

    # DB-IP publishes a new free build each month (CC-BY-4.0, no licence key).
    # Try the current month, then fall back to the previous one near month-start.
    today = Date.today
    candidates = [ today, today.prev_month ].map { |d| d.strftime("%Y-%m") }
    url = nil
    candidates.each do |ym|
      u = "https://download.db-ip.com/free/dbip-country-lite-#{ym}.mmdb.gz"
      begin
        URI.open(u) { |f| f.read(1) } # HEAD-ish probe
        url = u
        break
      rescue OpenURI::HTTPError
        next
      end
    end
    abort "geoip:fetch — no DB-IP build found for #{candidates.join(' or ')}" unless url

    puts "geoip:fetch — downloading #{url}"
    gz = URI.open(url, "rb", &:read)
    data = Zlib::GzipReader.new(StringIO.new(gz)).read
    File.binwrite(dest, data)
    puts "geoip:fetch — wrote #{(data.bytesize / 1024.0 / 1024).round(1)} MB to #{dest}"
  end
end
