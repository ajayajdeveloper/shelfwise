module Webhooks
  # Receives Shopify "products/update" webhooks.
  #
  # Verify -> record once -> enqueue -> answer 200 fast. The real work happens
  # in ProductSyncJob, so a slow database never makes Shopify time out and retry.
  class ProductUpdatesController < ApplicationController
    TOPIC = "products/update".freeze

    def create
      client = Client.find_by(client_code: request.path_parameters[:client_code])
      # Unknown client and bad signature get the same 401, so the endpoint
      # doesn't reveal which client codes exist.
      return head :unauthorized unless client && signature_valid_for?(client)

      webhook_id = request.headers["X-Shopify-Webhook-Id"]
      return head :bad_request if webhook_id.blank?

      payload = parse_payload
      return head :bad_request unless payload.is_a?(Hash)

      receipt_id = record_receipt_once(client, webhook_id, payload)
      # nil means we've seen this webhook before: acknowledge, do nothing.
      ProductSyncJob.perform_later(receipt_id) if receipt_id

      head :ok
    end

    private

    def signature_valid_for?(client)
      ShopifyWebhookVerifier.valid?(
        raw_body: request.raw_post,
        signature_header: request.headers["X-Shopify-Hmac-Sha256"],
        secret: client.webhook_secret
      )
    end

    def parse_payload
      JSON.parse(request.raw_post)
    rescue JSON::ParserError
      nil
    end

    # INSERT ... ON CONFLICT (client_id, webhook_id) DO NOTHING RETURNING id
    #
    # One atomic statement: if two copies of the same webhook arrive at the same
    # moment, the unique index lets exactly one insert through. A "SELECT, then
    # INSERT if missing" would let both through. Returns the new id, or nil.
    def record_receipt_once(client, webhook_id, payload)
      result = WebhookReceipt.insert(
        {
          client_id: client.id,
          webhook_id: webhook_id,
          topic: TOPIC,
          raw_payload: payload,
          status: "received",
          received_at: Time.current
        },
        unique_by: [ :client_id, :webhook_id ],
        returning: [ :id ]
      )
      result.rows.first&.first
    end
  end
end
