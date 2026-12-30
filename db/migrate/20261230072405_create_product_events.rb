# Storefront behaviour events. This is the high-volume table that analytics (Milestone 6) reads.
# In production it would be partitioned by month (see the ADR in Milestone 8); not partitioned here.
class CreateProductEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :product_events do |t|
      t.references :client, null: false, foreign_key: true, index: false
      t.bigint :product_id, null: false
      t.bigint :collection_id # null when the event happened outside a collection page
      t.string :event_type, null: false
      t.datetime :occurred_at, null: false
    end

    # Deliberately no foreign keys on product_id / collection_id: on a write-heavy, append-only
    # table they add a lookup per insert and complicate partitioning. Trade-off noted in INTERVIEW_NOTES.
    add_index :product_events, [ :client_id, :occurred_at ]
    # Normalized form so schema.rb is stable (see create_clients).
    add_check_constraint :product_events, "event_type::text = ANY (ARRAY['view'::text, 'click'::text, 'add_to_cart'::text])",
                         name: "product_events_event_type_allowed"
  end
end
