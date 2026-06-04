require 'rails_helper'

RSpec.describe "Auth", type: :request do
  describe "POST /api/v1/signup" do
    it "creates a user and returns JWT" do
      post "/api/v1/signup",
           params: { user: { email: "new@example.com", password: "password123", name: "Test User" } }.to_json,
           headers: { "Content-Type" => "application/json" }

      expect(response).to have_http_status(:created)
      body = JSON.parse(response.body)
      expect(body["data"]["email"]).to eq("new@example.com")
      expect(response.headers["Authorization"]).to be_present
    end

    it "returns errors for invalid data" do
      post "/api/v1/signup",
           params: { user: { email: "", password: "123", name: "" } }.to_json,
           headers: { "Content-Type" => "application/json" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to have_key("errors")
    end
  end

  describe "POST /api/v1/login" do
    let!(:user) { create(:user, email: "test@example.com", password: "password123") }

    it "returns JWT on valid credentials" do
      post "/api/v1/login",
           params: { user: { email: "test@example.com", password: "password123" } }.to_json,
           headers: { "Content-Type" => "application/json" }

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["data"]["email"]).to eq("test@example.com")
      expect(response.headers["Authorization"]).to match(/\ABearer /)
    end

    it "returns error for wrong password" do
      post "/api/v1/login",
           params: { user: { email: "test@example.com", password: "wrongpass" } }.to_json,
           headers: { "Content-Type" => "application/json" }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /api/v1/me" do
    let!(:user) { create(:user) }

    it "returns current user when authed" do
      authed_get "/api/v1/me", user: user

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["data"]["email"]).to eq(user.email)
    end

    it "returns 401 without auth" do
      get "/api/v1/me"
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "PATCH /api/v1/me" do
    let!(:user) { create(:user, name: "Old Name") }

    it "updates the signed-in user's name" do
      authed_patch "/api/v1/me", user: user,
        params: { user: { name: "New Name" } }.to_json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["data"]["name"]).to eq("New Name")
      expect(user.reload.name).to eq("New Name")
    end

    it "updates the email" do
      authed_patch "/api/v1/me", user: user,
        params: { user: { email: "updated@example.com" } }.to_json
      expect(response).to have_http_status(:ok)
      expect(user.reload.email).to eq("updated@example.com")
    end

    it "returns 422 for an invalid email" do
      authed_patch "/api/v1/me", user: user,
        params: { user: { email: "not-an-email" } }.to_json
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "returns 401 without auth" do
      patch "/api/v1/me", params: { user: { name: "x" } }.to_json,
        headers: { "Content-Type" => "application/json" }
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "DELETE /api/v1/logout" do
    let!(:user) { create(:user) }

    it "signs out successfully" do
      delete "/api/v1/logout", headers: auth_headers(user)
      expect(response).to have_http_status(:ok)
    end
  end
end
