FactoryBot.define do
  factory :qr_code do
    association :user
    name { Faker::Lorem.words(number: 3).join(" ").capitalize }
    qr_type { "url" }
    mode { "dynamic" }
    status { "active" }
    destination { Faker::Internet.url }
    scan_count { 0 }
    content { { url: Faker::Internet.url } }
    design { { fg: "gradient", style: "square" } }

    trait :static do
      mode { "static" }
      destination { nil }
    end

    trait :paused do
      status { "paused" }
    end

    trait :wifi do
      qr_type { "wifi" }
      mode { "static" }
      destination { nil }
      content { { ssid: "TestNet", password: "pass123", security: "WPA2" } }
    end

    trait :vcard do
      qr_type { "vcard" }
      mode { "static" }
      destination { nil }
      content do
        { name: "Test User", role: "Tester", company: "Acme",
          phone: "+48600000000", email: "test@acme.com", website: "https://acme.com" }
      end
    end

    trait :payment do
      qr_type { "payment" }
      mode { "static" }
      destination { nil }
      content do
        { payee: "Acme Corp", iban: "PL61109010140000071219814321",
          amount: "100.00", currency: "EUR", reference: "INV-001" }
      end
    end
  end
end
