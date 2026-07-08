FactoryBot.define do
  factory :payment_account do
    association :user
    provider { "stripe" }
    sequence(:external_customer_id) { |n| "cus_test_#{n}" }
    active { true }

    trait :inactive do
      active { false }
    end
  end
end
