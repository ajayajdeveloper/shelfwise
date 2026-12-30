require "rails_helper"

RSpec.describe ShopifyWebhookVerifier do
  let(:secret) { "client-shared-secret" }
  let(:raw_body) { %q({"id": 42,  "title":"Red Shirt"}) }

  # What Shopify would put in the X-Shopify-Hmac-Sha256 header.
  def shopify_signature(body, signing_secret = secret)
    OpenSSL::HMAC.base64digest("SHA256", signing_secret, body)
  end

  def verify(body: raw_body, header: shopify_signature(raw_body), with_secret: secret)
    described_class.valid?(raw_body: body, signature_header: header, secret: with_secret)
  end

  it "accepts a body signed with the client's secret" do
    expect(verify).to be(true)
  end

  it "rejects a body that was changed after signing" do
    expect(verify(body: raw_body.sub("Red", "Blue"))).to be(false)
  end

  it "rejects a signature made with a different secret" do
    expect(verify(header: shopify_signature(raw_body, "attacker-guess"))).to be(false)
  end

  it "rejects the same data re-encoded as JSON (bytes changed, so the HMAC changes)" do
    re_encoded = JSON.parse(raw_body).to_json

    expect(verify(body: re_encoded)).to be(false)
  end

  it "rejects a missing or blank signature header" do
    expect(verify(header: nil)).to be(false)
    expect(verify(header: "")).to be(false)
  end

  it "rejects when the client has no secret" do
    expect(verify(with_secret: nil)).to be(false)
  end

  it "rejects a malformed signature of a different length without raising" do
    expect(verify(header: "not-a-real-signature")).to be(false)
  end
end
