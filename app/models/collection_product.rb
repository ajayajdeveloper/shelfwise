# Join row: product X sits at position N in collection Y, optionally pinned to the top.
class CollectionProduct < ApplicationRecord
  belongs_to :client
  belongs_to :collection
  belongs_to :product

  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :product_id, uniqueness: { scope: [ :client_id, :collection_id ] }
  validate :collection_and_product_belong_to_client

  private

  # Friendly error for the common case. The composite foreign keys in the DB are the real guarantee.
  def collection_and_product_belong_to_client
    errors.add(:collection, "belongs to another client") if collection && collection.client_id != client_id
    errors.add(:product, "belongs to another client") if product && product.client_id != client_id
  end
end
