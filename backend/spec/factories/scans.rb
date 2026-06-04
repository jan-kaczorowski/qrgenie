FactoryBot.define do
  factory :scan do
    association :qr_code
    scanned_at { Time.current }
    device_type { "mobile" }
    os { "iOS" }
    country { "Poland" }
    city { "Warsaw" }
    referrer { nil }
  end
end
