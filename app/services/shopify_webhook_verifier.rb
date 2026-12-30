# Checks that a webhook really came from Shopify.
#
# Shopify signs the raw request body with the client's shared secret
# (HMAC-SHA256, base64) and sends it in the X-Shopify-Hmac-Sha256 header.
# We recompute it and compare.
#
# Always pass the raw body (request.raw_post), never re-encoded params:
# the HMAC is over the exact bytes, and re-encoding JSON changes them.
class ShopifyWebhookVerifier
  def self.valid?(raw_body:, signature_header:, secret:)
    return false if signature_header.blank? || secret.blank?

    expected_signature = OpenSSL::HMAC.base64digest("SHA256", secret, raw_body.to_s)

    # Constant-time comparison: `==` stops at the first differing character,
    # which leaks timing information an attacker can use to guess the signature.
    ActiveSupport::SecurityUtils.secure_compare(expected_signature, signature_header)
  end
end
