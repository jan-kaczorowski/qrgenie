require 'rails_helper'

RSpec.describe "Export API", type: :request do
  let!(:user)     { create(:user) }
  let!(:campaign) { create(:campaign, user: user) }
  let!(:qr_code)  { create(:qr_code, user: user, campaign: campaign) }
  let!(:lp)       { create(:landing_page, user: user) }

  describe "GET /api/v1/export" do
    it "returns 401 without auth" do
      get "/api/v1/export"
      expect(response).to have_http_status(:unauthorized)
    end

    context "when authenticated" do
      before { authed_get "/api/v1/export", user: user }

      it "returns 200" do
        expect(response).to have_http_status(:ok)
      end

      it "returns application/json content type" do
        expect(response.content_type).to include("application/json")
      end

      it "sets Content-Disposition attachment with a filename" do
        disposition = response.headers["Content-Disposition"]
        expect(disposition).to include("attachment")
        expect(disposition).to match(/qr-genie-export-\d{4}-\d{2}-\d{2}\.json/)
      end

      it "includes top-level keys: exported_at, user, campaigns, landing_pages, qr_codes" do
        body = JSON.parse(response.body)
        expect(body.keys).to include("exported_at", "user", "campaigns", "landing_pages", "qr_codes")
      end

      it "includes the user's email and plan" do
        body = JSON.parse(response.body)
        expect(body["user"]["email"]).to eq(user.email)
        expect(body["user"]["plan"]).to be_present
      end

      it "includes the seeded qr_code slug" do
        body = JSON.parse(response.body)
        slugs = body["qr_codes"].map { |q| q["slug"] }
        expect(slugs).to include(qr_code.slug)
      end

      it "includes redirect_histories on each qr_code" do
        body = JSON.parse(response.body)
        qr_entry = body["qr_codes"].find { |q| q["slug"] == qr_code.slug }
        expect(qr_entry).to have_key("redirect_histories")
        expect(qr_entry["redirect_histories"]).to be_an(Array)
      end

      it "includes campaigns" do
        body = JSON.parse(response.body)
        names = body["campaigns"].map { |c| c["name"] }
        expect(names).to include(campaign.name)
      end

      it "includes landing pages with public_url" do
        body = JSON.parse(response.body)
        expect(body["landing_pages"].first).to have_key("public_url")
      end
    end
  end
end
