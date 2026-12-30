# Development data: 3 clients x (2,000 products, 20 collections) and 200,000 storefront events.
# Run with: bin/rails db:seed   (wipes and rebuilds the seeded tables each time)
#
# insert_all sends one multi-row INSERT per batch and skips model callbacks and validations.
# That is why it is fast, and why the DB constraints from the migrations matter: they still apply.

abort("Refusing to seed in production") if Rails.env.production?

CLIENTS = [
  { client_code: "urban-threads", name: "Urban Threads", plan: "enterprise" },
  { client_code: "coastal-kicks", name: "Coastal Kicks", plan: "growth" },
  { client_code: "little-loom",   name: "Little Loom",   plan: "free" }
].freeze
PRODUCTS_PER_CLIENT = 2_000
COLLECTIONS_PER_CLIENT = 20
PRODUCTS_PER_COLLECTION = 60
PINNED_PER_COLLECTION = 3
TOTAL_EVENTS = 200_000
EVENT_BATCH_SIZE = 20_000
EVENT_WINDOW_DAYS = 30
# The last 2 collections per client are "just launched": only a trickle of events, so the
# "collections with 100+ views" filter in Milestone 6 has something real to exclude.
LOW_TRAFFIC_COLLECTIONS_PER_CLIENT = 2
LOW_TRAFFIC_EVENTS_PER_COLLECTION = 60

ADJECTIVES = %w[Classic Relaxed Slim Oversized Cropped Vintage Everyday Tailored Washed Organic].freeze
MATERIALS = %w[Linen Cotton Denim Wool Silk Corduroy Jersey Leather Canvas Cashmere].freeze
ITEMS = %w[Shirt Dress Jacket Trousers Skirt Sneakers Hoodie Blazer Tote Cardigan].freeze
COLLECTION_THEMES = %w[summer winter workwear weekend festive basics denim outerwear footwear accessories
                       new-arrivals bestsellers sale linen-edit monochrome travel loungewear party minimal heritage].freeze

# Same seed => same data on every run, so analytics results in Milestone 6 are reproducible.
random = Random.new(42)
seed_started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
now = Time.current

def log_step(message, started_at)
  elapsed_seconds = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at
  puts format("%-45s %6.2fs", message, elapsed_seconds)
end

# TRUNCATE ... RESTART IDENTITY resets ids so every run looks identical.
ActiveRecord::Base.connection.execute(<<~SQL)
  TRUNCATE product_events, collection_products, collections, products, webhook_receipts, clients
  RESTART IDENTITY CASCADE
SQL

clients = CLIENTS.map { |attributes| Client.create!(attributes) }
log_step("Created #{clients.size} clients", seed_started_at)

placements_by_client = {}

clients.each do |client|
  product_rows = Array.new(PRODUCTS_PER_CLIENT) do |index|
    {
      client_id: client.id,
      shopify_product_id: 7_000_000_000 + (client.id * 100_000) + index,
      title: "#{ADJECTIVES.sample(random: random)} #{MATERIALS.sample(random: random)} #{ITEMS.sample(random: random)}",
      price_cents: random.rand(499..19_999),
      tags: COLLECTION_THEMES.sample(random.rand(1..3), random: random),
      source_updated_at: now - random.rand(0..(90 * 24 * 3600))
    }
  end
  product_ids = Product.insert_all!(product_rows, returning: [ :id ]).rows.flatten

  collection_rows = COLLECTION_THEMES.first(COLLECTIONS_PER_CLIENT).map do |theme|
    { client_id: client.id, handle: theme, title: theme.tr("-", " ").capitalize, rules: { "tag" => theme } }
  end
  collection_ids = Collection.insert_all!(collection_rows, returning: [ :id ]).rows.flatten

  placement_rows = collection_ids.flat_map do |collection_id|
    product_ids.sample(PRODUCTS_PER_COLLECTION, random: random).each_with_index.map do |product_id, position|
      { client_id: client.id, collection_id: collection_id, product_id: product_id,
        position: position, pinned: position < PINNED_PER_COLLECTION }
    end
  end
  CollectionProduct.insert_all!(placement_rows)

  low_traffic_collection_ids = collection_ids.last(LOW_TRAFFIC_COLLECTIONS_PER_CLIENT)
  placements_by_client[client.id] = {
    product_ids: product_ids,
    placements: placement_rows.reject { |row| low_traffic_collection_ids.include?(row[:collection_id]) },
    low_traffic_placements: placement_rows.select { |row| low_traffic_collection_ids.include?(row[:collection_id]) }
  }
end
log_step("Inserted products, collections, placements", seed_started_at)

# Events: popular items get far more traffic (squaring a 0..1 random skews picks toward the
# front of the list), and views >> clicks >> add_to_cart, roughly like a real storefront.
def pick_skewed(items, random)
  items[(random.rand**2 * items.size).floor]
end

def pick_event_type(random)
  roll = random.rand
  if roll < 0.85 then "view"
  elsif roll < 0.97 then "click"
  else "add_to_cart"
  end
end

def build_event_row(client_id, product_id, collection_id, random, now)
  { client_id: client_id, product_id: product_id, collection_id: collection_id,
    event_type: pick_event_type(random), occurred_at: now - random.rand(0..(EVENT_WINDOW_DAYS * 24 * 3600)) }
end

low_traffic_event_count = clients.size * LOW_TRAFFIC_COLLECTIONS_PER_CLIENT * LOW_TRAFFIC_EVENTS_PER_COLLECTION
events_per_client = (TOTAL_EVENTS - low_traffic_event_count) / clients.size
clients.each_with_index do |client, client_index|
  # Give the last client the remainder so the total is exactly TOTAL_EVENTS.
  catalog = placements_by_client.fetch(client.id)
  low_traffic_rows = catalog[:low_traffic_placements].group_by { |row| row[:collection_id] }.flat_map do |_collection_id, rows|
    Array.new(LOW_TRAFFIC_EVENTS_PER_COLLECTION) do
      placement = rows.sample(random: random)
      build_event_row(client.id, placement[:product_id], placement[:collection_id], random, now)
    end
  end
  ProductEvent.insert_all!(low_traffic_rows)

  # Give the last client the remainder so the grand total is exactly TOTAL_EVENTS.
  remaining_events = TOTAL_EVENTS - low_traffic_event_count - (events_per_client * (clients.size - 1))
  events_for_this_client = client_index == clients.size - 1 ? remaining_events : events_per_client

  events_for_this_client.times.each_slice(EVENT_BATCH_SIZE) do |batch|
    event_rows = batch.map do
      if random.rand < 0.8
        placement = pick_skewed(catalog[:placements], random)
        product_id = placement[:product_id]
        collection_id = placement[:collection_id]
      else
        product_id = pick_skewed(catalog[:product_ids], random)
        collection_id = nil # e.g. a view from search or a direct product link
      end
      build_event_row(client.id, product_id, collection_id, random, now)
    end
    ProductEvent.insert_all!(event_rows)
  end
end
log_step("Inserted #{TOTAL_EVENTS} product events", seed_started_at)

# Refresh planner statistics so EXPLAIN plans in Milestone 3 reflect the real row counts.
ActiveRecord::Base.connection.execute("ANALYZE")

puts
{ Client => "clients", Product => "products", Collection => "collections",
  CollectionProduct => "collection_products", ProductEvent => "product_events" }.each do |model, label|
  puts format("%-22s %8d rows", label, model.count)
end
log_step("Done", seed_started_at)
