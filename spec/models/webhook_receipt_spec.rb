require "rails_helper"

RSpec.describe WebhookReceipt do
  subject(:webhook_receipt) { create(:webhook_receipt) }

  it { is_expected.to validate_uniqueness_of(:webhook_id).scoped_to(:client_id) }

  it "rejects a duplicate delivery for the same client at the database level" do
    duplicate = build(:webhook_receipt, client: webhook_receipt.client, webhook_id: webhook_receipt.webhook_id)

    expect { duplicate.save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "accepts the same webhook_id for a different client" do
    expect(build(:webhook_receipt, webhook_id: webhook_receipt.webhook_id).save).to be(true)
  end
end
