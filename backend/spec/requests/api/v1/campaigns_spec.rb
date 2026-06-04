require 'rails_helper'

RSpec.describe "Campaigns API", type: :request do
  let!(:user)     { create(:user) }
  let!(:campaign) { create(:campaign, user: user) }

  describe "GET /api/v1/campaigns" do
    it "returns user's campaigns" do
      authed_get "/api/v1/campaigns", user: user
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["data"]).to be_an(Array)
      expect(body["data"].first["name"]).to eq(campaign.name)
      expect(body["data"].first).to include("qr_codes_count", "scan_count")
      expect(body["data"].first).not_to have_key("attributes")
    end
  end

  describe "POST /api/v1/campaigns" do
    it "creates a campaign" do
      expect {
        authed_post "/api/v1/campaigns", user: user,
          params: { campaign: { name: "New Campaign", color: "#FF0000" } }.to_json
      }.to change(Campaign, :count).by(1)
      expect(response).to have_http_status(:created)
    end
  end

  describe "GET /api/v1/campaigns/:id" do
    it "returns the campaign" do
      authed_get "/api/v1/campaigns/#{campaign.id}", user: user
      expect(response).to have_http_status(:ok)
    end
  end

  describe "PATCH /api/v1/campaigns/:id" do
    it "updates the campaign" do
      authed_patch "/api/v1/campaigns/#{campaign.id}", user: user,
        params: { campaign: { name: "Renamed", color: "#00FF00" } }.to_json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["data"]["name"]).to eq("Renamed")
    end
  end

  describe "DELETE /api/v1/campaigns/:id" do
    it "destroys the campaign" do
      expect {
        authed_delete "/api/v1/campaigns/#{campaign.id}", user: user
      }.to change(Campaign, :count).by(-1)
      expect(response).to have_http_status(:no_content)
    end
  end
end
