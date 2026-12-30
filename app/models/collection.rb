class Collection < ApplicationRecord
  belongs_to :client
  # The ordering lives on the association, so collection.collection_products is always
  # "pinned first, then by position", the order the storefront shows (Milestone 3).
  has_many :collection_products, -> { order(pinned: :desc, position: :asc) }, dependent: :delete_all
  has_many :products, through: :collection_products

  validates :handle, presence: true, uniqueness: { scope: :client_id },
                     format: { with: /\A[a-z0-9][a-z0-9-]*\z/, message: "only lowercase letters, digits and dashes" }
  validates :title, presence: true
end
