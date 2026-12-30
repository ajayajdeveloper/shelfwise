require "rails_helper"

RSpec.describe Product do
  subject(:product) { create(:product) }

  describe "associations" do
    it { is_expected.to belong_to(:client) }
    it { is_expected.to have_many(:collections).through(:collection_products) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_uniqueness_of(:shopify_product_id).scoped_to(:client_id) }
    it { is_expected.to validate_numericality_of(:price_cents).only_integer.is_greater_than_or_equal_to(0) }
  end

  describe "scopes" do
    it ".tagged returns products that have the tag" do
      summer_product = create(:product, tags: %w[summer])
      create(:product, tags: %w[winter])

      expect(described_class.tagged("summer")).to contain_exactly(summer_product)
    end

    it ".synced_since returns products changed at or after the given time" do
      fresh_product = create(:product, source_updated_at: 1.hour.ago)
      create(:product, source_updated_at: 3.days.ago)

      expect(described_class.synced_since(1.day.ago)).to contain_exactly(fresh_product)
    end
  end

  describe "database constraints" do
    it "allows the same shopify_product_id under two different clients" do
      other_client_product = build(:product, shopify_product_id: product.shopify_product_id)

      expect(other_client_product.save).to be(true)
    end

    it "rejects a duplicate shopify_product_id within one client, even when validations are skipped" do
      duplicate = build(:product, client: product.client, shopify_product_id: product.shopify_product_id)

      expect { duplicate.save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects a negative price" do
      expect { product.update_column(:price_cents, -1) }.to raise_error(ActiveRecord::CheckViolation)
    end
  end
end
