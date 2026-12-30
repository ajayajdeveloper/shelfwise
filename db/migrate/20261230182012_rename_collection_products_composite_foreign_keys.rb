# Gives the two tenant-isolation foreign keys readable names, so a violation
# reads "collection_products_product_same_client" instead of "fk_rails_91594a69bc".
#
# RENAME CONSTRAINT only updates the system catalog: no table rewrite, no
# re-validation of rows, so it is instant even on a large table.
class RenameCollectionProductsCompositeForeignKeys < ActiveRecord::Migration[8.1]
  RENAMES = {
    "fk_rails_a72b546d7f" => "collection_products_collection_same_client",
    "fk_rails_91594a69bc" => "collection_products_product_same_client"
  }.freeze

  def up
    RENAMES.each { |old_name, new_name| rename_constraint(old_name, new_name) }
  end

  def down
    RENAMES.each { |old_name, new_name| rename_constraint(new_name, old_name) }
  end

  private

  def rename_constraint(from, to)
    # strong_migrations can't inspect raw SQL, so it asks us to vouch for it.
    # Safe: a catalog-only rename, see the comment at the top.
    safety_assured do
      execute "ALTER TABLE collection_products RENAME CONSTRAINT #{from} TO #{to}"
    end
  end
end
