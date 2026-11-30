# One shopping list line the user already has at home, identified like the line itself:
# the normalised ingredient name and its measure. Clearing the weekly plan deletes them all.
class StockedItem < ApplicationRecord
  normalizes :name, with: ->(name) { ShoppingList.normalize_name(name) }

  validates :name, presence: true
  validates :measure, inclusion: { in: Ingredient::MEASURES.map(&:to_s) }
end
