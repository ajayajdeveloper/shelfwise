require "rails_helper"

RSpec.describe ProductUpserter do
  let(:client) { create(:client) }
  let(:ten_am) { Time.utc(2026, 12, 30, 10, 0) }
  let(:five_past) { Time.utc(2026, 12, 30, 10, 5) }

  def upsert(title:, updated_at:, for_client: client, price_cents: 2_500, tags: [ "linen" ])
    described_class.call(
      client_id: for_client.id,
      shopify_product_id: 7001,
      title: title,
      price_cents: price_cents,
      tags: tags,
      source_updated_at: updated_at
    )
  end

  def stored_product(for_client = client)
    Product.find_by!(client: for_client, shopify_product_id: 7001)
  end

  it "inserts a product it hasn't seen and returns true" do
    result = upsert(title: "Linen Shirt", updated_at: ten_am, tags: [ "linen", "summer sale" ])

    expect(result).to be(true)
    expect(stored_product).to have_attributes(
      title: "Linen Shirt", price_cents: 2_500, tags: [ "linen", "summer sale" ], source_updated_at: ten_am
    )
  end

  it "applies a newer update to the same row and returns true" do
    upsert(title: "Linen Shirt", updated_at: ten_am)
    original_id = stored_product.id

    result = upsert(title: "Linen Shirt v2", updated_at: five_past, price_cents: 1_999, tags: [])

    expect(result).to be(true)
    expect(Product.count).to eq(1)
    expect(stored_product).to have_attributes(
      id: original_id, title: "Linen Shirt v2", price_cents: 1_999, tags: [], source_updated_at: five_past
    )
  end

  it "ignores an OLDER update that arrives late and returns false" do
    upsert(title: "Newer (10:05)", updated_at: five_past)

    result = upsert(title: "Older (10:00)", updated_at: ten_am)

    expect(result).to be(false)
    expect(stored_product).to have_attributes(title: "Newer (10:05)", source_updated_at: five_past)
  end

  it "ignores the exact same update delivered twice and returns false" do
    upsert(title: "Linen Shirt", updated_at: ten_am)

    expect(upsert(title: "Linen Shirt", updated_at: ten_am)).to be(false)
  end

  it "keeps created_at from the first insert and moves updated_at on update" do
    travel_to(Time.utc(2027, 1, 1, 9, 0)) { upsert(title: "v1", updated_at: ten_am) }
    travel_to(Time.utc(2027, 1, 1, 9, 30)) { upsert(title: "v2", updated_at: five_past) }

    expect(stored_product.created_at).to eq(Time.utc(2027, 1, 1, 9, 0))
    expect(stored_product.updated_at).to eq(Time.utc(2027, 1, 1, 9, 30))
  end

  it "treats the same Shopify id under another client as a different product" do
    other_client = create(:client)
    upsert(title: "Client A's shirt", updated_at: five_past)

    upsert(title: "Client B's shirt", updated_at: ten_am, for_client: other_client)

    expect(Product.count).to eq(2)
    expect(stored_product.title).to eq("Client A's shirt")
    expect(stored_product(other_client).title).to eq("Client B's shirt")
  end
end
