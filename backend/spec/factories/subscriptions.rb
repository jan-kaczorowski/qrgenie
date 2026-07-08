FactoryBot.define do
  factory :subscription do
    association :user
    association :product
    sequence(:external_id) { |n| "sub_test_#{n}" }
    status { "active" }
    current_period_start { Time.current }
    current_period_end { 1.month.from_now }
    cancel_at_period_end { false }
    quantity { 1 }

    trait :active do
      status { "active" }
    end

    trait :trialing do
      status { "trialing" }
    end

    trait :canceled do
      status { "canceled" }
    end

    trait :past_due do
      status { "past_due" }
    end

    trait :unpaid do
      status { "unpaid" }
    end

    trait :cancel_at_period_end do
      cancel_at_period_end { true }
    end
  end
end
