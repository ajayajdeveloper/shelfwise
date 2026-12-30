require "rails_helper"

RSpec.describe Collection do
  subject(:collection) { create(:collection) }

  describe "associations" do
    it { is_expected.to belong_to(:client) }
    it { is_expected.to have_many(:products).through(:collection_products) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_uniqueness_of(:handle).scoped_to(:client_id) }
    it { is_expected.not_to allow_value("Summer Edit").for(:handle) }
  end

  it "lists products pinned first, then by position" do
    client = collection.client
    first_by_position = create(:collection_product, client: client, collection: collection, position: 0)
    pinned_but_later = create(:collection_product, client: client, collection: collection, position: 5, pinned: true)
    second_by_position = create(:collection_product, client: client, collection: collection, position: 1)

    expect(collection.products).to eq([ pinned_but_later.product, first_by_position.product, second_by_position.product ])
  end
end
