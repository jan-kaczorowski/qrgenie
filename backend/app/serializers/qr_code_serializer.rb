class QrCodeSerializer
  include JSONAPI::Serializer
  set_type :qr_code

  attributes :name, :qr_type, :mode, :status, :slug, :content, :design,
             :destination, :scan_count, :last_scan_at, :redirect_locked,
             :created_at, :updated_at

  attribute :short_url do |object, params|
    host = params[:host] || "localhost:3000"
    "https://#{host}/r/#{object.slug}"
  end

  attribute :encoded_value do |object, params|
    host = params[:host] || "localhost:3000"
    object.encoded_value(host)
  end

  attribute :campaign_id do |object|
    object.campaign_id
  end

  attribute :landing_page_id do |object|
    object.landing_page_id
  end
end
