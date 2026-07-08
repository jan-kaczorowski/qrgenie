FactoryBot.define do
  factory :webhook do
    provider { "stripe" }
    event_type { "checkout.session.completed" }
    sequence(:stripe_event_id) { |n| "evt_test_#{n}" }
    payload { { id: stripe_event_id, type: event_type }.to_json }
    status { "pending" }

    trait :processed do
      status { "processed" }
      processed_at { Time.current }
    end

    trait :failed do
      status { "failed" }
    end
  end
end
