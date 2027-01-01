# Writes one product from Shopify using "newer wins":
#   - product not stored yet          -> insert it
#   - stored, incoming is NEWER       -> update it
#   - stored, incoming is older/same  -> leave it alone (late or duplicate message)
#
# Must be ONE SQL statement, so two jobs running at once can't both decide to write.
#
# Returns true if a row was inserted or updated, false if it was skipped.
class ProductUpserter
  def self.call(client_id:, shopify_product_id:, title:, price_cents:, tags:, source_updated_at:)
    sql = <<~SQL
      INSERT INTO products (client_id, shopify_product_id, title, price_cents, tags,
                            source_updated_at, created_at, updated_at)
      VALUES (:client_id, :shopify_product_id, :title, :price_cents, CAST(:tags AS text[]),
              :source_updated_at, :now, :now)
      ON CONFLICT (client_id, shopify_product_id) DO UPDATE
      SET title = EXCLUDED.title,
      price_cents = EXCLUDED.price_cents,
      tags = EXCLUDED.tags,
      source_updated_at = EXCLUDED.source_updated_at,
      updated_at = EXCLUDED.updated_at
      WHERE products.source_updated_at < EXCLUDED.source_updated_at
      RETURNING id
    SQL

    values = {
      client_id: client_id,
      shopify_product_id: shopify_product_id,
      title: title,
      price_cents: price_cents,
      tags: PG::TextEncoder::Array.new.encode(tags), # ["a", "b"] -> "{a,b}"
      source_updated_at: source_updated_at,
      now: Time.current # app clock, so specs can control it with travel_to
    }

    # sanitize_sql_array safely quotes each value into the placeholders (no SQL injection).
    result = Product.connection.exec_query(Product.sanitize_sql_array([ sql, values ]), "ProductUpserter")
    result.rows.any?
  end
end
