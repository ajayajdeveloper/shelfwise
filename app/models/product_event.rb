# Append-only storefront event. Read by analytics (Milestone 6), never updated.
class ProductEvent < ApplicationRecord
  EVENT_TYPES = %w[view click add_to_cart].freeze

  belongs_to :client
  belongs_to :product
  belongs_to :collection, optional: true # optional: allows a NULL collection_id

  enum :event_type, EVENT_TYPES.index_with(&:itself), validate: true

  validates :occurred_at, presence: true

  scope :occurred_between, ->(from, to) { where(occurred_at: from...to) }
end
