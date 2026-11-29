# Ingredients used to have one free-text unit ("1 cup", "10 slices"). They now have a numeric
# quantity and an optional unit from a fixed list. Existing rows are converted: the leading number
# becomes the quantity, a recognised unit is kept, and any other text is appended to the name so
# nothing the user typed is lost.
class SplitIngredientUnitIntoQuantityAndUnit < ActiveRecord::Migration[8.1]
  UNITS = %w[tsp tbsp g mg kg ml l cups].freeze
  UNIT_ALIASES = { "cup" => "cups" }.freeze

  # Isolated from app/models so later model changes can't break this migration.
  class MigrationIngredient < ActiveRecord::Base
    self.table_name = "ingredients"
  end

  def up
    add_column :ingredients, :quantity, :decimal, precision: 10, scale: 3
    change_column_null :ingredients, :unit, true
    MigrationIngredient.reset_column_information

    MigrationIngredient.find_each do |ingredient|
      text = ingredient.unit.to_s.strip
      number, rest = text.match(/\A(\d+(?:\.\d+)?)\s*(.*)\z/)&.captures
      rest = number ? rest : text
      unit = UNIT_ALIASES.fetch(rest.downcase, rest.downcase)

      if UNITS.include?(unit)
        ingredient.update_columns(quantity: number || 1, unit: unit)
      else
        name = rest.empty? ? ingredient.name : "#{ingredient.name} (#{rest})"
        ingredient.update_columns(quantity: number || 1, unit: nil, name: name)
      end
    end

    change_column_null :ingredients, :quantity, false
  end

  def down
    MigrationIngredient.reset_column_information
    MigrationIngredient.find_each do |ingredient|
      amount = [ ingredient.quantity.to_s("F").delete_suffix(".0"), ingredient.unit ].compact.join(" ")
      ingredient.update_columns(unit: amount)
    end

    change_column_null :ingredients, :unit, false
    remove_column :ingredients, :quantity
  end
end
