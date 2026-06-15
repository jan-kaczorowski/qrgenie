require 'rails_helper'

RSpec.describe "QrCodes API", type: :request do
  let!(:user) { create(:user) }
  let!(:qr)   { create(:qr_code, user: user) }

  describe "GET /api/v1/qr_codes" do
    it "returns user's QR codes" do
      authed_get "/api/v1/qr_codes", user: user
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["data"]).to be_an(Array)
      expect(body["data"].first["name"]).to eq(qr.name)
    end

    it "filters by campaign_id" do
      campaign = create(:campaign, user: user)
      qr2 = create(:qr_code, user: user, campaign: campaign)
      authed_get "/api/v1/qr_codes?campaign_id=#{campaign.id}", user: user
      body = JSON.parse(response.body)
      ids = body["data"].map { |d| d["id"] }
      expect(ids).to include(qr2.id)
      expect(ids).not_to include(qr.id)
    end

    it "filters by type" do
      wifi_qr = create(:qr_code, :wifi, user: user)
      authed_get "/api/v1/qr_codes?type=wifi", user: user
      body = JSON.parse(response.body)
      types = body["data"].map { |d| d["qr_type"] }
      expect(types).to all(eq("wifi"))
    end

    it "returns 401 without auth" do
      get "/api/v1/qr_codes"
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "POST /api/v1/qr_codes" do
    it "creates a new QR code" do
      expect {
        authed_post "/api/v1/qr_codes", user: user,
          params: {
            qr_code: {
              name: "Test Code",
              qr_type: "url",
              mode: "dynamic",
              destination: "https://example.com",
              content: { url: "https://example.com" },
              design: { fg: "gradient", style: "square" }
            }
          }.to_json
      }.to change(QrCode, :count).by(1)

      expect(response).to have_http_status(:created)
      body = JSON.parse(response.body)
      expect(body["data"]["name"]).to eq("Test Code")
      expect(body["data"]["slug"]).to be_present
      # encoded_value/slug/mode must be at top level for the frontend
      expect(body["data"]).to include("slug", "mode", "encoded_value", "short_url")
      expect(body["data"]).not_to have_key("attributes")
      expect(body["data"]).not_to have_key("type")
    end

    it "returns errors for invalid data" do
      authed_post "/api/v1/qr_codes", user: user,
        params: { qr_code: { name: "", qr_type: "badtype", mode: "wrong" } }.to_json
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "assigns the code to a campaign when campaign_id is provided" do
      campaign = create(:campaign, user: user)
      authed_post "/api/v1/qr_codes", user: user,
        params: {
          qr_code: {
            name: "Campaign Code",
            qr_type: "url",
            mode: "dynamic",
            destination: "https://example.com",
            content: { url: "https://example.com" },
            design: { fg: "gradient", style: "square" },
            campaign_id: campaign.id
          }
        }.to_json

      expect(response).to have_http_status(:created)
      body = JSON.parse(response.body)
      expect(body["data"]["campaign_id"]).to eq(campaign.id)
      new_qr = QrCode.find(body["data"]["id"])
      expect(new_qr.campaign_id).to eq(campaign.id)
    end

    it "GET ?campaign_id=X filters correctly to only that campaign's codes" do
      campaign = create(:campaign, user: user)
      in_campaign  = create(:qr_code, user: user, campaign: campaign)
      out_campaign = create(:qr_code, user: user)

      authed_get "/api/v1/qr_codes?campaign_id=#{campaign.id}", user: user
      body = JSON.parse(response.body)
      ids = body["data"].map { |d| d["id"] }
      expect(ids).to include(in_campaign.id)
      expect(ids).not_to include(out_campaign.id)
      expect(ids).not_to include(qr.id)
    end
  end

  describe "GET /api/v1/qr_codes/:id" do
    it "returns the QR code with redirect_histories as a flat array" do
      qr.redirect_histories.create!(from_value: "https://old.com", to_value: "https://new.com")
      authed_get "/api/v1/qr_codes/#{qr.id}", user: user
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["data"]["id"]).to eq(qr.id)
      expect(body["data"]["slug"]).to be_present
      expect(body["data"]).not_to have_key("attributes")
      expect(body["data"]["redirect_histories"]).to be_an(Array)
      rh = body["data"]["redirect_histories"].first
      expect(rh).to include("id", "from_value", "to_value", "created_at")
    end

    it "returns 404 for another user's code" do
      other_qr = create(:qr_code)
      authed_get "/api/v1/qr_codes/#{other_qr.id}", user: user
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /api/v1/qr_codes/:id" do
    it "updates name" do
      authed_patch "/api/v1/qr_codes/#{qr.id}", user: user,
        params: { qr_code: { name: "New Name" } }.to_json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["data"]["name"]).to eq("New Name")
    end

    it "records redirect history when destination changes on dynamic code" do
      expect {
        authed_patch "/api/v1/qr_codes/#{qr.id}", user: user,
          params: { qr_code: { destination: "https://new-destination.com" } }.to_json
      }.to change(RedirectHistory, :count).by(1)
    end

    it "does NOT record history when destination is first set" do
      no_dest_qr = create(:qr_code, user: user, destination: nil)
      expect {
        authed_patch "/api/v1/qr_codes/#{no_dest_qr.id}", user: user,
          params: { qr_code: { destination: "https://first-dest.com" } }.to_json
      }.not_to change(RedirectHistory, :count)
    end

    context "when redirect_locked is true" do
      before { qr.update!(redirect_locked: true, destination: "https://locked.com") }

      it "rejects a destination change with 422" do
        authed_patch "/api/v1/qr_codes/#{qr.id}", user: user,
          params: { qr_code: { destination: "https://hacker.com" } }.to_json
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["errors"]).to include("Destination is locked for this code")
        expect(qr.reload.destination).to eq("https://locked.com")
      end

      it "still allows non-destination updates" do
        authed_patch "/api/v1/qr_codes/#{qr.id}", user: user,
          params: { qr_code: { name: "Renamed" } }.to_json
        expect(response).to have_http_status(:ok)
        expect(qr.reload.name).to eq("Renamed")
      end

      it "can be unlocked, then destination is editable again" do
        authed_patch "/api/v1/qr_codes/#{qr.id}", user: user,
          params: { qr_code: { redirect_locked: false } }.to_json
        authed_patch "/api/v1/qr_codes/#{qr.id}", user: user,
          params: { qr_code: { destination: "https://new.com" } }.to_json
        expect(response).to have_http_status(:ok)
        expect(qr.reload.destination).to eq("https://new.com")
      end
    end
  end

  describe "DELETE /api/v1/qr_codes/:id" do
    it "destroys the QR code" do
      expect {
        authed_delete "/api/v1/qr_codes/#{qr.id}", user: user
      }.to change(QrCode, :count).by(-1)
      expect(response).to have_http_status(:no_content)
    end
  end

  describe "POST /api/v1/qr_codes/:id/duplicate" do
    it "clones the QR code with a new slug" do
      expect {
        authed_post "/api/v1/qr_codes/#{qr.id}/duplicate", user: user
      }.to change(QrCode, :count).by(1)
      expect(response).to have_http_status(:created)
      # UUID PKs aren't sequential, so QrCode.last is undefined — fetch the clone
      # by the id the API returned.
      new_qr = QrCode.find(JSON.parse(response.body)["data"]["id"])
      expect(new_qr.slug).not_to eq(qr.slug)
      expect(new_qr.scan_count).to eq(0)
    end
  end

  describe "POST /api/v1/qr_codes/:id/pause" do
    it "sets status to paused" do
      authed_post "/api/v1/qr_codes/#{qr.id}/pause", user: user
      expect(response).to have_http_status(:ok)
      expect(qr.reload.status).to eq("paused")
    end
  end

  describe "POST /api/v1/qr_codes/:id/unpause" do
    before { qr.update!(status: "paused") }

    it "sets status to active" do
      authed_post "/api/v1/qr_codes/#{qr.id}/unpause", user: user
      expect(response).to have_http_status(:ok)
      expect(qr.reload.status).to eq("active")
    end
  end

  describe "GET /api/v1/qr_codes/:id/analytics" do
    before { create(:scan, qr_code: qr) }

    it "returns analytics data" do
      authed_get "/api/v1/qr_codes/#{qr.id}/analytics", user: user
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["data"]).to have_key("totals")
      expect(body["data"]["totals"]["scans"]).to be >= 1
    end
  end
end
