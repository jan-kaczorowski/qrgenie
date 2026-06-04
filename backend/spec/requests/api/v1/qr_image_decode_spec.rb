require 'rails_helper'
require 'open3'
require 'tempfile'

# Decodes the rendered PNG with `zbarimg` to PROVE the code is scannable for
# every module style × color × logo combination. Skips gracefully when the
# zbar binary is unavailable so CI without it stays green.
RSpec.describe "QR Image scannability (PNG decode)", type: :request do
  ZBAR = `which zbarimg`.strip

  def decode_png(bytes)
    file = Tempfile.new(["qr", ".png"], binmode: true)
    file.write(bytes)
    file.close
    out, _err, _status = Open3.capture3(ZBAR, "--quiet", "--raw", file.path)
    # zbar appends a trailing newline to the raw payload
    out.sub(/\n\z/, "")
  ensure
    file&.unlink
  end

  before do
    skip "zbarimg not installed" if ZBAR.empty?
  end

  payload = "https://example.com"

  %w[square rounded dots].each do |style|
    %w[#000000 gradient].each do |fg|
      [false, true].each do |logo|
        it "decodes style=#{style} fg=#{fg} logo=#{logo}" do
          params = { data: payload, style: style, fg: fg }
          params[:logo] = "true" if logo
          params[:ecc]  = logo ? "h" : "m"

          get "/api/v1/qr.png", params: params
          expect(response).to have_http_status(:ok)
          expect(decode_png(response.body)).to eq(payload)
        end
      end
    end
  end

  it "decodes a realistic WiFi payload in dots style" do
    wifi = "WIFI:T:WPA2;S:TestNet;P:password123;;"
    get "/api/v1/qr.png", params: { data: wifi, style: "dots", fg: "gradient" }
    expect(decode_png(response.body)).to eq(wifi)
  end
end
