class CreateCollections < ActiveRecord::Migration[8.1]
  def change
    create_table :collections do |t|
      t.references :client, null: false, foreign_key: true, index: false
      t.string :handle, null: false # URL slug, e.g. "summer-dresses"
      t.string :title, null: false
      t.jsonb :rules, null: false, default: {}
      t.timestamps
    end

    add_index :collections, [ :client_id, :handle ], unique: true
    add_index :collections, [ :client_id, :id ], unique: true # target for tenant-safe composite foreign keys
  end
end
