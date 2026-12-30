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
    add_check_constraint :clients, "plan IN ('free', 'growth', 'enterprise')", name: "clients_plan_allowed"
  end
end
