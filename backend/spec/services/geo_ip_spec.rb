require "rails_helper"

RSpec.describe GeoIp do
  describe ".country_for" do
    it "returns nil for blank, private, and loopback addresses" do
      ["", nil, "127.0.0.1", "10.0.0.5", "192.168.1.20", "172.16.4.4", "::1"].each do |ip|
        expect(described_class.country_for(ip)).to be_nil
      end
    end

    it "never raises on malformed input" do
      expect { described_class.country_for("not-an-ip") }.not_to raise_error
      expect(described_class.country_for("not-an-ip")).to be_nil
    end

    context "when the GeoIP database is present" do
      before { skip "no GeoIP database installed (run `rails geoip:fetch`)" unless described_class.available? }

      it "resolves well-known public IPs to their country" do
        expect(described_class.country_for("8.8.8.8")).to eq("United States")
        expect(described_class.country_for("193.219.28.1")).to eq("Poland")
      end
    end
  end
end
