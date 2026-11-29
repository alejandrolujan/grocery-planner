class AddInWeeklyPlanToRecipes < ActiveRecord::Migration[8.1]
  def change
    add_column :recipes, :in_weekly_plan, :boolean, default: false, null: false
  end
end
