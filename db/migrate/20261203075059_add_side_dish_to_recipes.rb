class AddSideDishToRecipes < ActiveRecord::Migration[8.1]
  def change
    add_column :recipes, :side_dish, :boolean, default: false, null: false
  end
end
