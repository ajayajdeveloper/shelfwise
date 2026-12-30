FactoryBot.define do
  factory :product_event do
    client
    product { association :product, client: client }
    event_type { "view" }
    occurred_at { Time.current }
  end
end
