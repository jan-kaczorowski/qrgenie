require 'rails_helper'

RSpec.describe "QR Image Endpoints", type: :request do
  describe "GET /api/v1/qr.svg" do
    it "returns SVG content" do
      get "/api/v1/qr.svg", params: { data: "https://example.com" }
      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include("image/svg+xml")
      expect(response.body).to start_with("<svg")
    end

    it "works with gradient fg" do
      get "/api/v1/qr.svg", params: { data: "test", fg: "gradient", style: "dots" }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("linearGradient")
    end

    it "works with hex fg" do
      get "/api/v1/qr.svg", params: { data: "test", fg: "#030A17", style: "rounded" }
      expect(response).to have_http_status(:ok)
    end

    it "includes frame label when frame param given" do
      get "/api/v1/qr.svg", params: { data: "test", frame: "SCAN ME" }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("SCAN ME")
    end

    it "accepts POST for long payloads" do
      post "/api/v1/qr.svg",
           params: { data: "BEGIN:VCARD\nFN:Test\nEND:VCARD" }.to_json,
           headers: { "Content-Type" => "application/json" }
      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include("image/svg+xml")
    end
  end

  describe "GET /api/v1/qr.png" do
    it "returns PNG content with correct magic bytes" do
      get "/api/v1/qr.png", params: { data: "https://example.com" }
      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include("image/png")
      # PNG magic bytes: 0x89 PNG \r\n \x1a \n
      expect(response.body.bytes[0..7]).to eq([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
    end

    it "returns PNG for dots style" do
      get "/api/v1/qr.png", params: { data: "test", style: "dots" }
      expect(response).to have_http_status(:ok)
      expect(response.body.bytes[0]).to eq(0x89)
    end
  end

  describe "GET /api/v1/qr.pdf" do
    it "returns PDF content" do
      get "/api/v1/qr.pdf", params: { data: "https://example.com" }
      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include("application/pdf")
      expect(response.body).to start_with("%PDF")
    end
  end
end
