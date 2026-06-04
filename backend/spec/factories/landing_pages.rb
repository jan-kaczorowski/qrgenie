FactoryBot.define do
  factory :landing_page do
    association :user
    template { "vcard" }
    title { Faker::Company.name }
    published { true }
    data do
      {
        name: Faker::Name.name,
        role: "Founder",
        company: Faker::Company.name,
        phone: "+48600120340",
        email: Faker::Internet.email
      }
    end
  end
end
