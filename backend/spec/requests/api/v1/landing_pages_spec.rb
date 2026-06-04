require 'rails_helper'

RSpec.describe "LandingPages API", type: :request do
  let!(:user) { create(:user) }
  let!(:lp)   { create(:landing_page, user: user) }

  describe "GET /api/v1/landing_pages" do
    it "returns user's landing pages" do
      authed_get "/api/v1/landing_pages", user: user
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["data"]).to be_an(Array)
    end
  end

  describe "POST /api/v1/landing_pages" do
    it "creates a landing page" do
      expect {
        authed_post "/api/v1/landing_pages", user: user,
          params: {
            landing_page: {
              template: "vcard",
              title: "My Card",
              published: true,
              data: { name: "Alice", phone: "+48600000000" }
            }
          }.to_json
      }.to change(LandingPage, :count).by(1)
      expect(response).to have_http_status(:created)
      body = JSON.parse(response.body)
      expect(body["data"]["public_url"]).to include("/p/")
      expect(body["data"]["slug"]).to be_present
      expect(body["data"]).not_to have_key("attributes")
    end
  end

  describe "GET /api/v1/landing_pages/:id" do
    it "returns the landing page" do
      authed_get "/api/v1/landing_pages/#{lp.id}", user: user
      expect(response).to have_http_status(:ok)
    end
  end

  describe "PATCH /api/v1/landing_pages/:id" do
    it "updates the landing page" do
      authed_patch "/api/v1/landing_pages/#{lp.id}", user: user,
        params: { landing_page: { title: "New Title" } }.to_json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["data"]["title"]).to eq("New Title")
    end
  end

  describe "DELETE /api/v1/landing_pages/:id" do
    it "destroys the landing page" do
      expect {
        authed_delete "/api/v1/landing_pages/#{lp.id}", user: user
      }.to change(LandingPage, :count).by(-1)
      expect(response).to have_http_status(:no_content)
    end
  end
end
