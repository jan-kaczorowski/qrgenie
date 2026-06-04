FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    name { Faker::Name.name }
    password { "password123" }
    password_confirmation { "password123" }
    plan { "free" }

    after(:create) do |user|
      user.update_column(:jti, SecureRandom.uuid) if user.jti.blank?
    end
  end
end
