require 'rails_helper'

RSpec.describe "Analytics API", type: :request do
  let!(:user) { create(:user) }
  let!(:qr)   { create(:qr_code, user: user) }

  before do
    5.times { create(:scan, qr_code: qr, scanned_at: 2.days.ago) }
    2.times { create(:scan, qr_code: qr, scanned_at: 10.days.ago, device_type: "desktop", os: "Windows", country: "Germany") }
  end

  describe "GET /api/v1/analytics" do
    it "returns analytics shape" do
      authed_get "/api/v1/analytics?range=30d", user: user
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      data = body["data"]
      expect(data).to have_key("totals")
      expect(data).to have_key("series")
      expect(data).to have_key("top_countries")
      expect(data).to have_key("devices")
      expect(data).to have_key("top_codes")
      expect(data).to have_key("campaigns")
      expect(data["totals"]["scans"]).to eq(7)
    end

    it "filters by range=7d" do
      authed_get "/api/v1/analytics?range=7d", user: user
      body = JSON.parse(response.body)
      expect(body["data"]["totals"]["scans"]).to eq(5) # only last 2 days scans
    end

    it "returns 401 without auth" do
      get "/api/v1/analytics"
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /api/v1/analytics.csv" do
    it "returns CSV data" do
      headers = auth_headers(user)
      get "/api/v1/analytics.csv", headers: headers
      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include("text/csv")
      expect(response.body).to include("date,qr_code_id")
    end
  end
end
