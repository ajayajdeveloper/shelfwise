FactoryBot.define do
  factory :collection_product do
    client
    # Build the collection and product under the SAME client as this row.
    collection { association :collection, client: client }
    product { association :product, client: client }
    sequence(:position) { |number| number }
  end
end
