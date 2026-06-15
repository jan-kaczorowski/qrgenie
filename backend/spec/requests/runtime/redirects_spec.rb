require 'rails_helper'

RSpec.describe "Runtime Redirects", type: :request do
  let!(:user)    { create(:user) }
  let!(:qr_code) { create(:qr_code, user: user, mode: "dynamic", destination: "https://example.com", status: "active") }

  describe "GET /r/:slug" do
    it "redirects to destination (302) and creates a Scan" do
      expect {
        get "/r/#{qr_code.slug}"
      }.to change(Scan, :count).by(1)

      expect(response).to have_http_status(:found)
      expect(response.location).to eq("https://example.com")
    end

    it "increments scan_count" do
      get "/r/#{qr_code.slug}"
      expect(qr_code.reload.scan_count).to eq(1)
    end

    it "renders paused page for paused codes" do
      qr_code.update!(status: "paused")
      get "/r/#{qr_code.slug}"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("paused")
    end

    it "returns 404 for unknown slug" do
      get "/r/unknown0"
      expect(response).to have_http_status(:not_found)
    end

    it "logs correct device type from User-Agent" do
      get "/r/#{qr_code.slug}",
          headers: { "User-Agent" => "Mozilla/5.0 (iPhone; CPU iPhone OS 15_0 like Mac OS X) AppleWebKit/605.1.15" }
      scan = qr_code.scans.order(:created_at).last
      expect(scan.device_type).to eq("mobile")
      expect(scan.os).to eq("iOS")
    end
  end
end
