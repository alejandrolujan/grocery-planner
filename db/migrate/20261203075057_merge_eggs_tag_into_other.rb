class MergeEggsTagIntoOther < ActiveRecord::Migration[8.1]
  # Isolated from app/models so later model changes can't break this migration.
  class MigrationRecipe < ActiveRecord::Base
    self.table_name = "recipes"
  end

  def up
    MigrationRecipe.find_each do |recipe|
      next unless recipe.protein_tags.include?("eggs")

      recipe.update_columns(protein_tags: recipe.protein_tags.map { |tag| tag == "eggs" ? "other" : tag }.uniq)
    end
  end

  def down
    # Nothing to undo: once merged, former eggs tags can't be told apart from other.
  end
end
