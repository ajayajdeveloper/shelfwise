class Product < ApplicationRecord
  belongs_to :client
  has_many :collection_products, dependent: :delete_all
  has_many :collections, through: :collection_products

  validates :shopify_product_id, presence: true, uniqueness: { scope: :client_id }
  validates :title, presence: true
  validates :price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :source_updated_at, presence: true

  # Scopes are named, chainable query pieces: Product.tagged("summer").synced_since(1.day.ago)
  # `->(tag) { ... }` is a lambda (an anonymous function), like `(tag) => ...` in JS.
  scope :tagged, ->(tag) { where("? = ANY(tags)", tag) }
  scope :synced_since, ->(time) { where(source_updated_at: time..) }
end
