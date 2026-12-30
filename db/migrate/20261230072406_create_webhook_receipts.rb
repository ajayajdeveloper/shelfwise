# Every webhook we accept, stored raw before processing (fast ack + replayable, Milestone 2).
class CreateWebhookReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :webhook_receipts do |t|
      t.references :client, null: false, foreign_key: true, index: false
      t.string :webhook_id, null: false # Shopify's delivery id; a repeat means a duplicate delivery
      t.string :topic, null: false      # e.g. "products/update"
      t.jsonb :raw_payload, null: false
      t.string :status, null: false, default: "received"
      t.datetime :received_at, null: false
    end

    # The idempotency guard: the same delivery can only be stored once per client.
    add_index :webhook_receipts, [ :client_id, :webhook_id ], unique: true
    # Normalized form so schema.rb is stable (see create_clients).
    add_check_constraint :webhook_receipts, "status::text = ANY (ARRAY['received'::text, 'processed'::text, 'failed'::text])",
                         name: "webhook_receipts_status_allowed"
  end
end
