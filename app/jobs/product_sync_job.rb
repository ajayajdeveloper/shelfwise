# Applies one received Shopify webhook to the products table.
# Placeholder: the next piece loads the receipt, runs the newer-wins upsert
# (hand-written) and marks the receipt processed.
class ProductSyncJob < ApplicationJob
  queue_as :default

  def perform(webhook_receipt_id)
  end
end
