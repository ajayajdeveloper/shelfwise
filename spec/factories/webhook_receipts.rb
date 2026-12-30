FactoryBot.define do
  factory :webhook_receipt do
    client
    sequence(:webhook_id) { |number| "webhook-#{number}" }
    topic { "products/update" }
    raw_payload { { "id" => 1 } }
    received_at { Time.current }
  end
end
