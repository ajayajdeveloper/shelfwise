FactoryBot.define do
  factory :client do
    # sequence gives each built record a unique value: store-1, store-2, ...
    sequence(:client_code) { |number| "store-#{number}" }
    name { "Test Store" }
    plan { "free" }
  end
end
