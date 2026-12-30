FactoryBot.define do
  factory :collection do
    client
    sequence(:handle) { |number| "collection-#{number}" }
    title { "Summer Edit" }
  end
end
