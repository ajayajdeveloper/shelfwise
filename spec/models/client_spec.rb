require "rails_helper"

RSpec.describe Client do
  subject(:client) { create(:client) }

  describe "associations" do
    it { is_expected.to have_many(:products) }
    it { is_expected.to have_many(:collections) }
    it { is_expected.to have_many(:product_events) }
    it { is_expected.to have_many(:webhook_receipts) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:client_code) }
    it { is_expected.to validate_uniqueness_of(:client_code) }
    it { is_expected.to allow_value("acme-shoes-2").for(:client_code) }
    it { is_expected.not_to allow_value("Acme Shoes").for(:client_code) }

    it do
      is_expected.to define_enum_for(:plan)
        .with_values(free: "free", growth: "growth", enterprise: "enterprise")
        .backed_by_column_of_type(:string)
        .validating
    end
  end

  it "generates a webhook secret on create" do
    expect(client.webhook_secret).to be_present
    expect(client.webhook_secret.length).to eq(32)
  end

  describe "database constraints (they hold even when validations are skipped)" do
    it "rejects a duplicate client_code" do
      duplicate_row = { client_code: client.client_code, name: "Copy", plan: "free", webhook_secret: "secret" }

      expect { described_class.insert_all!([ duplicate_row ]) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects a plan outside the allowed list" do
      bad_row = { client_code: "bad-plan", name: "Bad", plan: "platinum", webhook_secret: "secret" }

      expect { described_class.insert_all!([ bad_row ]) }.to raise_error(ActiveRecord::CheckViolation)
    end
  end
end
