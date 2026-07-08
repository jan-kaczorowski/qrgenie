FactoryBot.define do
  factory :order do
    association :user
    association :product
    order_type { "subscription" }
    amount_cents { 1900 }
    currency { "PLN" }
    status { "pending" }
    stripe_payment_intent_id { nil }
    metadata { {} }

    trait :succeeded do
      status { "succeeded" }
    end

    trait :failed do
      status { "failed" }
    end

    trait :refunded do
      status { "refunded" }
    end

    trait :one_time do
      order_type { "one_time" }
    end

    trait :top_up do
      order_type { "top_up" }
    end

    trait :with_payment_intent do
      sequence(:stripe_payment_intent_id) { |n| "pi_test_#{n}" }
    end
  end
end
