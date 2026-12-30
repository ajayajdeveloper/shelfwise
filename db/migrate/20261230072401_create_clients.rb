# A client is one tenant: one store that sends us its catalog.
class CreateClients < ActiveRecord::Migration[8.1]
  def change
    create_table :clients do |t|
      t.string :client_code, null: false
      t.string :name, null: false
      t.string :plan, null: false, default: "free"
      t.string :webhook_secret, null: false
      t.timestamps
    end

    add_index :clients, :client_code, unique: true
    # Written in Postgres's own normalized form (explicit ::text casts). A plain `plan IN (...)` gets
    # rewritten differently on each round-trip through schema.rb, which made the CI schema check flaky.
    add_check_constraint :clients, "plan::text = ANY (ARRAY['free'::text, 'growth'::text, 'enterprise'::text])",
                         name: "clients_plan_allowed"
  end
end
