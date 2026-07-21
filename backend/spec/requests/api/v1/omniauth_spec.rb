require 'rails_helper'

RSpec.describe "OAuth social login", type: :request do
  # OmniAuth test_mode short-circuits the request phase straight to the callback, so we
  # drive the callback route directly with a registered mock AuthHash.
  def code_from(location)
    Rack::Utils.parse_query(URI(location).query)["code"]
  end

  def error_from(location)
    Rack::Utils.parse_query(URI(location).query)["oauth_error"]
  end

  describe "GET /api/v1/auth/:provider/callback" do
    it "creates a user + identity and redirects to the SPA with a one-time code" do
      mock_oauth(email: "new@example.com", name: "New User")

      expect {
        get "/api/v1/auth/google_oauth2/callback"
      }.to change(User, :count).by(1).and change(Identity, :count).by(1)

      expect(response).to have_http_status(:found)
      expect(response.location).to include("/auth/callback")
      expect(code_from(response.location)).to be_present
    end

    it "refuses to merge into a pre-existing account and redirects with account_exists" do
      create(:user, email: "existing@example.com")
      mock_oauth(email: "existing@example.com")

      expect {
        get "/api/v1/auth/google_oauth2/callback"
      }.to change(User, :count).by(0).and change(Identity, :count).by(0)

      expect(response).to have_http_status(:found)
      expect(response.location).to include("/login")
      expect(error_from(response.location)).to eq("account_exists")
    end

    it "redirects to /login with an error when the email is unverified" do
      mock_oauth(email: "nope@example.com", email_verified: false)

      get "/api/v1/auth/google_oauth2/callback"

      expect(response).to have_http_status(:found)
      expect(response.location).to include("/login")
      expect(error_from(response.location)).to eq("email_unverified")
    end
  end

  describe "OAuth failure endpoint" do
    it "redirects to /login with the failure reason" do
      get "/api/v1/auth/failure", params: { message: "access_denied" }
      expect(response).to have_http_status(:found)
      expect(response.location).to include("/login")
      expect(error_from(response.location)).to eq("access_denied")
    end
  end

  describe "POST /api/v1/oauth/exchange" do
    it "swaps a valid code for a working JWT and burns the code" do
      with_memory_cache do
        mock_oauth(email: "flow@example.com", name: "Flow User")
        get "/api/v1/auth/google_oauth2/callback"
        code = code_from(response.location)

        post "/api/v1/oauth/exchange", params: { code: code }.to_json,
             headers: { "Content-Type" => "application/json" }

        expect(response).to have_http_status(:ok)
        token = response.headers["Authorization"]
        expect(token).to match(/\ABearer /)

        # The minted token authenticates a normal API request.
        get "/api/v1/me", headers: { "Authorization" => token }
        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["data"]["email"]).to eq("flow@example.com")

        # Second redemption of the same code fails (single-use).
        post "/api/v1/oauth/exchange", params: { code: code }.to_json,
             headers: { "Content-Type" => "application/json" }
        expect(response).to have_http_status(:unauthorized)
      end
    end

    it "rejects an unknown code" do
      with_memory_cache do
        post "/api/v1/oauth/exchange", params: { code: "bogus" }.to_json,
             headers: { "Content-Type" => "application/json" }
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
