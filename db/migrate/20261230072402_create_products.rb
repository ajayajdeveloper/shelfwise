class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.references :client, null: false, foreign_key: true, index: false
      t.bigint :shopify_product_id, null: false
      t.string :title, null: false
      t.integer :price_cents, null: false, default: 0
      t.text :tags, array: true, null: false, default: []
      t.datetime :source_updated_at, null: false # when Shopify last changed it; drives "newer wins" in Milestone 2
      t.timestamps
    end

    # One row per Shopify product per tenant. This is the conflict target for the upsert in Milestone 2.
    add_index :products, [ :client_id, :shopify_product_id ], unique: true
    # Lets other tables point at (client_id, id), so the DB can reject cross-tenant links.
    add_index :products, [ :client_id, :id ], unique: true
    add_check_constraint :products, "price_cents >= 0", name: "products_price_non_negative"
  end
end
