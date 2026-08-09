FactoryBot.define do
  factory :user_log do
    association :user
    action { "subscription.updated" }
    data { {} }
  end
end
