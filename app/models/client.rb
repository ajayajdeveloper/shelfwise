# One tenant (one store). Every other model belongs to a client.
class Client < ApplicationRecord
  PLANS = %w[free growth enterprise].freeze

  # String-backed enum: stores "growth" in the column (readable in SQL), and gives
  # client.growth?, Client.growth (a scope), and client.enterprise! for free.
  # validate: true turns an unknown plan into a validation error instead of an exception.
  enum :plan, PLANS.index_with(&:itself), validate: true

  # Generates a random secret on create. Used to verify HMAC signatures on webhooks (Milestone 2).
  has_secure_token :webhook_secret, length: 32

  has_many :products, dependent: :restrict_with_exception
  has_many :collections, dependent: :restrict_with_exception
  has_many :collection_products, dependent: :restrict_with_exception
  has_many :product_events, dependent: :restrict_with_exception
  has_many :webhook_receipts, dependent: :restrict_with_exception

  validates :client_code, presence: true, uniqueness: true,
                          format: { with: /\A[a-z0-9][a-z0-9-]*\z/, message: "only lowercase letters, digits and dashes" }
  validates :name, presence: true
end
