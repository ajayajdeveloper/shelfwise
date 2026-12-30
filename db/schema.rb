# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_30_072406) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "clients", force: :cascade do |t|
    t.string "client_code", null: false
    t.string "name", null: false
    t.string "plan", default: "free", null: false
    t.string "webhook_secret", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_code"], name: "index_clients_on_client_code", unique: true
    t.check_constraint "plan::text = ANY (ARRAY['free'::character varying, 'growth'::character varying, 'enterprise'::character varying]::text[])", name: "clients_plan_allowed"
  end

  create_table "collection_products", force: :cascade do |t|
    t.bigint "client_id", null: false
    t.bigint "collection_id", null: false
    t.bigint "product_id", null: false
    t.integer "position", null: false
    t.boolean "pinned", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id", "collection_id", "position"], name: "idx_on_client_id_collection_id_position_73e9b9fed7"
    t.index ["client_id", "collection_id", "product_id"], name: "idx_on_client_id_collection_id_product_id_34bf3e6530", unique: true
    t.index ["client_id", "product_id"], name: "index_collection_products_on_client_id_and_product_id"
    t.check_constraint "\"position\" >= 0", name: "collection_products_position_non_negative"
  end

  create_table "collections", force: :cascade do |t|
    t.bigint "client_id", null: false
    t.string "handle", null: false
    t.string "title", null: false
    t.jsonb "rules", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id", "handle"], name: "index_collections_on_client_id_and_handle", unique: true
    t.index ["client_id", "id"], name: "index_collections_on_client_id_and_id", unique: true
  end

  create_table "product_events", force: :cascade do |t|
    t.bigint "client_id", null: false
    t.bigint "product_id", null: false
    t.bigint "collection_id"
    t.string "event_type", null: false
    t.datetime "occurred_at", null: false
    t.index ["client_id", "occurred_at"], name: "index_product_events_on_client_id_and_occurred_at"
    t.check_constraint "event_type::text = ANY (ARRAY['view'::character varying, 'click'::character varying, 'add_to_cart'::character varying]::text[])", name: "product_events_event_type_allowed"
  end

  create_table "products", force: :cascade do |t|
    t.bigint "client_id", null: false
    t.bigint "shopify_product_id", null: false
    t.string "title", null: false
    t.integer "price_cents", default: 0, null: false
    t.text "tags", default: [], null: false, array: true
    t.datetime "source_updated_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id", "id"], name: "index_products_on_client_id_and_id", unique: true
    t.index ["client_id", "shopify_product_id"], name: "index_products_on_client_id_and_shopify_product_id", unique: true
    t.check_constraint "price_cents >= 0", name: "products_price_non_negative"
  end

  create_table "webhook_receipts", force: :cascade do |t|
    t.bigint "client_id", null: false
    t.string "webhook_id", null: false
    t.string "topic", null: false
    t.jsonb "raw_payload", null: false
    t.string "status", default: "received", null: false
    t.datetime "received_at", null: false
    t.index ["client_id", "webhook_id"], name: "index_webhook_receipts_on_client_id_and_webhook_id", unique: true
    t.check_constraint "status::text = ANY (ARRAY['received'::character varying, 'processed'::character varying, 'failed'::character varying]::text[])", name: "webhook_receipts_status_allowed"
  end

  add_foreign_key "collection_products", "clients"
  add_foreign_key "collection_products", "collections", column: ["client_id", "collection_id"], primary_key: ["client_id", "id"], on_delete: :cascade
  add_foreign_key "collection_products", "products", column: ["client_id", "product_id"], primary_key: ["client_id", "id"], on_delete: :cascade
  add_foreign_key "collections", "clients"
  add_foreign_key "product_events", "clients"
  add_foreign_key "products", "clients"
  add_foreign_key "webhook_receipts", "clients"
end
