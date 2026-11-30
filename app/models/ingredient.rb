class Ingredient < ApplicationRecord
  # Each unit's measure and its size in that measure's base unit (g or ml), so the shopping list
  # can add compatible amounts. Cups and spoons are US sizes. Order is the form's select order.
  UNIT_MEASURES = {
    "tsp" => [ :volume, BigDecimal("4.92892") ],
    "tbsp" => [ :volume, BigDecimal("14.78676") ],
    "g" => [ :mass, BigDecimal("1") ],
    "mg" => [ :mass, BigDecimal("0.001") ],
    "kg" => [ :mass, BigDecimal("1000") ],
    "ml" => [ :volume, BigDecimal("1") ],
    "l" => [ :volume, BigDecimal("1000") ],
    "cups" => [ :volume, BigDecimal("236.588") ]
  }.freeze
  UNITS = UNIT_MEASURES.keys.freeze
  # An ingredient with no unit is counted (4 eggs).
  MEASURES = %i[ mass volume count ].freeze

  belongs_to :recipe

  # The unit select submits "" for "no unit".
  normalizes :unit, with: ->(unit) { unit.strip.presence }

  validates :name, presence: true
  validates :quantity, numericality: { greater_than: 0 }
  validates :unit, inclusion: { in: UNITS }, allow_nil: true

  def self.measure_for(unit)
    unit.nil? ? :count : UNIT_MEASURES.fetch(unit).first
  end

  def self.factor_for(unit)
    UNIT_MEASURES.fetch(unit).last
  end
end
