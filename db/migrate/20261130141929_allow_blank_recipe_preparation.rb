class AllowBlankRecipePreparation < ActiveRecord::Migration[8.1]
  def change
    change_column_null :recipes, :preparation, true
  end
end
