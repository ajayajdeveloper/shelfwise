require "rails_helper"

RSpec.describe CollectionProduct do
  let(:tenant_a) { create(:client) }
  let(:tenant_b) { create(:client) }
  let(:collection_of_a) { create(:collection, client: tenant_a) }
  let(:product_of_b) { create(:product, client: tenant_b) }

  describe "validations" do
    subject { build(:collection_product) }

    it { is_expected.to validate_numericality_of(:position).only_integer.is_greater_than_or_equal_to(0) }
  end

  describe "tenant isolation" do
    it "is invalid when the product belongs to another client" do
      cross_tenant_link = build(:collection_product, client: tenant_a, collection: collection_of_a, product: product_of_b)

      expect(cross_tenant_link).not_to be_valid
      expect(cross_tenant_link.errors[:product]).to include("belongs to another client")
    end

    it "is rejected by the composite foreign key even when validations are skipped" do
      cross_tenant_link = build(:collection_product, client: tenant_a, collection: collection_of_a, product: product_of_b)

      expect { cross_tenant_link.save(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end
end
