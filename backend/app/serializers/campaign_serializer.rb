class CampaignSerializer
  include JSONAPI::Serializer
  set_type :campaign
  attributes :name, :color, :created_at

  attribute :qr_codes_count do |object|
    object.qr_codes.count
  end

  attribute :scan_count do |object|
    object.scan_count
  end
end
