FactoryBot.define do
  # The products table has a unique index on (plan_key, interval).
  # To avoid collisions in tests that create multiple default products,
  # we use a sequence to rotate through all six valid combinations.
  PRODUCT_COMBOS = [
    %w[pro month],
    %w[pro year],
    %w[business month],
    %w[business year],
    %w[free month],
    %w[free year]
  ].freeze

  factory :product do
    sequence(:name) { |n| "Product #{n}" }
    description { "Test product description" }
    # Rotate through valid plan_key/interval pairs so consecutive creates don't collide.
    sequence(:plan_key) { |n| PRODUCT_COMBOS[n % PRODUCT_COMBOS.length][0] }
    sequence(:interval)  { |n| PRODUCT_COMBOS[n % PRODUCT_COMBOS.length][1] }
    amount_cents { 1900 }
    currency { "PLN" }
    active { true }

    trait :pro_monthly do
      plan_key { "pro" }
      interval { "month" }
      amount_cents { 1900 }
    end

    trait :pro_yearly do
      plan_key { "pro" }
      interval { "year" }
      amount_cents { 19000 }
    end

    trait :business_monthly do
      plan_key { "business" }
      interval { "month" }
      amount_cents { 4900 }
    end

    trait :business_yearly do
      plan_key { "business" }
      interval { "year" }
      amount_cents { 49000 }
    end

    trait :inactive do
      active { false }
    end
  end
end
