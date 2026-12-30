require "rails_helper"

RSpec.describe "POST /webhooks/:client_code/products_update" do
  let(:client) { create(:client) }
  let(:body) do
    { id: 7001, title: "Linen Shirt", updated_at: "2026-12-30T10:00:00Z" }.to_json
  end

  # Sends the request the way Shopify does: raw JSON body, signature and
  # webhook id in headers.
  def deliver(body: self.body, client_code: client.client_code,
              signature: OpenSSL::HMAC.base64digest("SHA256", client.webhook_secret, body),
              webhook_id: "wh-1")
    post products_update_webhook_path(client_code),
         params: body,
         headers: {
           "CONTENT_TYPE" => "application/json",
           "X-Shopify-Hmac-Sha256" => signature,
           "X-Shopify-Webhook-Id" => webhook_id,
           "X-Shopify-Topic" => "products/update"
         }
  end

  context "with a valid signed delivery" do
    it "returns 200, stores the raw payload and enqueues the sync job" do
      expect { deliver }.to change(WebhookReceipt, :count).by(1)
        .and have_enqueued_job(ProductSyncJob).exactly(:once)

      expect(response).to have_http_status(:ok)
      receipt = WebhookReceipt.last
      expect(receipt).to have_attributes(
        client_id: client.id, webhook_id: "wh-1", topic: "products/update", status: "received"
      )
      expect(receipt.raw_payload).to eq(JSON.parse(body))
    end

    it "passes the receipt id to the job" do
      deliver

      expect(ProductSyncJob).to have_been_enqueued.with(WebhookReceipt.last.id)
    end
  end

  context "when the same webhook is delivered twice" do
    it "acknowledges the repeat with 200 but stores and enqueues nothing new" do
      deliver

      expect { deliver }.not_to change(WebhookReceipt, :count)
      expect(response).to have_http_status(:ok)
      expect(ProductSyncJob).to have_been_enqueued.exactly(:once)
    end

    it "treats the same webhook id from two different clients as two webhooks" do
      other_client = create(:client)
      deliver
      other_signature = OpenSSL::HMAC.base64digest("SHA256", other_client.webhook_secret, body)

      expect {
        deliver(client_code: other_client.client_code, signature: other_signature)
      }.to change(WebhookReceipt, :count).by(1)
    end
  end

  context "when the request can't be trusted" do
    it "returns 401 for a bad signature and stores nothing" do
      expect { deliver(signature: "forged") }.not_to change(WebhookReceipt, :count)

      expect(response).to have_http_status(:unauthorized)
      expect(ProductSyncJob).not_to have_been_enqueued
    end

    it "returns 401 for a body changed after signing" do
      signed_for_original = OpenSSL::HMAC.base64digest("SHA256", client.webhook_secret, body)

      deliver(body: body.sub("Linen", "Fake"), signature: signed_for_original)

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns the same 401 for an unknown client code" do
      deliver(client_code: "no-such-store", signature: "anything")

      expect(response).to have_http_status(:unauthorized)
    end
  end

  context "when a signed request is malformed" do
    it "returns 400 without a webhook id" do
      expect { deliver(webhook_id: nil) }.not_to change(WebhookReceipt, :count)

      expect(response).to have_http_status(:bad_request)
    end

    it "returns 400 for a body that isn't a JSON object" do
      deliver(body: "not json")

      expect(response).to have_http_status(:bad_request)
    end
  end
end
