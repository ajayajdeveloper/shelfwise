# Which products appear in which collection, and in what order.
class CreateCollectionProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :collection_products do |t|
      t.references :client, null: false, foreign_key: true, index: false
      t.bigint :collection_id, null: false
      t.bigint :product_id, null: false
      t.integer :position, null: false
      t.boolean :pinned, null: false, default: false
      t.timestamps

      # Composite foreign keys: the collection and the product must belong to the SAME client as this row.
      # A plain FK on product_id alone would happily link tenant A's collection to tenant B's product.
      # Declared inside create_table (not a later add_foreign_key) so they are created with the empty
      # table, which strong_migrations accepts as safe.
      t.foreign_key :collections, column: [ :client_id, :collection_id ], primary_key: [ :client_id, :id ], on_delete: :cascade
      t.foreign_key :products, column: [ :client_id, :product_id ], primary_key: [ :client_id, :id ], on_delete: :cascade
    end

    # Serves "pinned first, then by position" for one collection (Milestone 3).
    add_index :collection_products, [ :client_id, :collection_id, :position ]
    add_index :collection_products, [ :client_id, :collection_id, :product_id ], unique: true
    add_index :collection_products, [ :client_id, :product_id ] # a product's collections; also backs the product FK
    add_check_constraint :collection_products, "position >= 0", name: "collection_products_position_non_negative"
  end
end
