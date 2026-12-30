FactoryBot.define do
  factory :product do
    client
    sequence(:shopify_product_id) { |number| 1_000_000 + number }
    title { "Linen Shirt" }
    price_cents { 2_499 }
    tags { %w[summer linen] }
    source_updated_at { Time.current }
  end
end
