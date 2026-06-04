FactoryBot.define do
  factory :campaign do
    name { Faker::Company.name }
    color { "#0176E4" }
    association :user
  end
end
