class Ingredient < ApplicationRecord
  UNITS = %w[tsp tbsp g mg kg ml l cups].freeze

  belongs_to :recipe

  # The unit select submits "" for "no unit".
  normalizes :unit, with: ->(unit) { unit.strip.presence }

  validates :name, presence: true
  validates :quantity, numericality: { greater_than: 0 }
  validates :unit, inclusion: { in: UNITS }, allow_nil: true
end
