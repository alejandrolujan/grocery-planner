require "test_helper"

class IngredientTest < ActiveSupport::TestCase
  test "the unit list keeps its order and values" do
    assert_equal %w[tsp tbsp g mg kg ml l cups], Ingredient::UNITS
  end

  test "each unit has a measure, and no unit means a count" do
    assert_equal :count, Ingredient.measure_for(nil)
    assert_equal :mass, Ingredient.measure_for("kg")
    assert_equal :volume, Ingredient.measure_for("cups")
  end
end
