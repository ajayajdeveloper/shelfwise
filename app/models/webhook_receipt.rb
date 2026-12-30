# Raw record of every webhook delivery we accepted, written before any processing (Milestone 2).
class WebhookReceipt < ApplicationRecord
  STATUSES = %w[received processed failed].freeze

  belongs_to :client

  enum :status, STATUSES.index_with(&:itself), validate: true

  validates :webhook_id, presence: true, uniqueness: { scope: :client_id }
  validates :topic, :received_at, presence: true
  validates :raw_payload, exclusion: { in: [ nil ], message: "can't be blank" }
end
