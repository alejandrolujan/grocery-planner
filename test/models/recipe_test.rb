require "test_helper"

class RecipeTest < ActiveSupport::TestCase
  def build_recipe(**overrides)
    Recipe.new({
      name: "Fish tacos",
      preparation: "Grill the fish.\nAssemble the tacos.",
      portions: 2,
      protein_tags: [ "fish" ],
      ingredients_attributes: [ { name: "White fish", quantity: "400", unit: "g" } ]
    }.merge(overrides))
  end

  test "saves a recipe with all fields and its ingredients" do
    recipe = build_recipe

    assert_difference [ "Recipe.count", "Ingredient.count" ], 1 do
      assert recipe.save, recipe.errors.full_messages.to_sentence
    end
    assert_equal [ [ "White fish", 400, "g" ] ], recipe.reload.ingredients.pluck(:name, :quantity, :unit)
  end

  test "requires a name" do
    recipe = build_recipe(name: " ")

    assert_not recipe.valid?
    assert recipe.errors.added?(:name, :blank)
  end

  test "preparation is optional and a blank one is stored as nil" do
    [ nil, "", "  \n " ].each do |preparation|
      recipe = build_recipe(preparation:)

      assert recipe.save, recipe.errors.full_messages.to_sentence
      assert_nil recipe.reload.preparation
    end
  end

  test "requires portions to be a whole number of at least 1" do
    [ 0, -1, 2.5, nil ].each do |portions|
      recipe = build_recipe(portions: portions)

      assert_not recipe.valid?, "portions #{portions.inspect} should be invalid"
      assert recipe.errors.include?(:portions)
    end
  end

  test "requires at least one ingredient" do
    recipe = build_recipe(ingredients_attributes: [])

    assert_not recipe.valid?
    assert_includes recipe.errors[:ingredients], "must include at least one ingredient"
  end

  test "requires each ingredient to have a name" do
    recipe = build_recipe(ingredients_attributes: [ { name: "", quantity: "1", unit: "cups" } ])

    assert_not recipe.valid?
    assert recipe.errors.include?(:"ingredients.name")
  end

  test "requires each ingredient quantity to be a number above 0" do
    [ "", "abc", "0", "-1" ].each do |quantity|
      recipe = build_recipe(ingredients_attributes: [ { name: "Milk", quantity: quantity, unit: "ml" } ])

      assert_not recipe.valid?, "quantity #{quantity.inspect} should be invalid"
      assert recipe.errors.include?(:"ingredients.quantity")
    end
  end

  test "accepts fractional quantities" do
    recipe = build_recipe(ingredients_attributes: [ { name: "Milk", quantity: "0.5", unit: "cups" } ])

    assert recipe.save, recipe.errors.full_messages.to_sentence
    assert_equal BigDecimal("0.5"), recipe.ingredients.first.reload.quantity
  end

  test "unit is optional and must be one of the listed units" do
    assert build_recipe(ingredients_attributes: [ { name: "Eggs", quantity: "4", unit: "" } ]).valid?
    assert_nil build_recipe(ingredients_attributes: [ { name: "Eggs", quantity: "4", unit: "" } ]).ingredients.first.unit

    Ingredient::UNITS.each do |unit|
      assert build_recipe(ingredients_attributes: [ { name: "Milk", quantity: "1", unit: unit } ]).valid?, "#{unit} should be valid"
    end

    recipe = build_recipe(ingredients_attributes: [ { name: "Bread", quantity: "10", unit: "slices" } ])
    assert_not recipe.valid?
    assert recipe.errors.include?(:"ingredients.unit")
  end

  test "ignores all-blank ingredient rows" do
    recipe = build_recipe(ingredients_attributes: [ { name: "White fish", quantity: "400", unit: "g" }, { name: "", quantity: "", unit: "" } ])

    assert recipe.save, recipe.errors.full_messages.to_sentence
    assert_equal 1, recipe.ingredients.count
  end

  test "protein tags are optional" do
    [ [], [ "" ] ].each do |tags|
      recipe = build_recipe(protein_tags: tags)

      assert recipe.save, recipe.errors.full_messages.to_sentence
      assert_equal [], recipe.reload.protein_tags
    end
  end

  test "rejects unknown protein tags" do
    [ [ "lamb" ], [ "fish", "lamb" ] ].each do |tags|
      recipe = build_recipe(protein_tags: tags)

      assert_not recipe.valid?, "protein_tags #{tags.inspect} should be invalid"
      assert_includes recipe.errors[:protein_tags], "contains an unknown protein"
    end
  end

  test "drops blank and duplicate protein tags" do
    assert_equal [ "fish" ], build_recipe(protein_tags: [ "", "fish", "fish" ]).protein_tags
  end

  test "rejects an edit that removes every ingredient and keeps them saved" do
    recipe = recipes(:bolognese)
    removals = recipe.ingredients.map { |ingredient| { id: ingredient.id, _destroy: "1" } }

    assert_no_difference "Ingredient.count" do
      assert_not recipe.update(ingredients_attributes: removals)
    end
    assert_includes recipe.errors[:ingredients], "must include at least one ingredient"
  end

  test "a new recipe is not in the weekly plan" do
    recipe = build_recipe
    recipe.save!

    assert_not recipe.reload.in_weekly_plan
  end

  test "in_weekly_plan returns only planned recipes" do
    assert_equal [ recipes(:tacos) ], Recipe.in_weekly_plan.to_a
  end

  test "destroying a recipe deletes its ingredients" do
    assert_difference "Ingredient.count", -2 do
      recipes(:bolognese).destroy!
    end
  end

  test "chicken is a protein and eggs no longer is" do
    assert build_recipe(protein_tags: %w[chicken]).valid?

    recipe = build_recipe(protein_tags: %w[eggs])
    assert_not recipe.valid?
    assert_includes recipe.errors[:protein_tags], "contains an unknown protein"
  end

  test "side dishes and main dishes split the recipes" do
    side = build_recipe(name: "Rice", side_dish: true, protein_tags: [])
    side.save!

    assert_equal [ side ], Recipe.side_dishes.to_a
    assert_equal Recipe.count - 1, Recipe.main_dishes.count
    assert_not_includes Recipe.main_dishes, side
  end

  test "clearing the weekly plan empties it and its stocked marks only" do
    StockedItem.create!(name: "milk", measure: "volume")

    assert_no_difference "Recipe.count" do
      Recipe.clear_weekly_plan!
    end
    assert_not Recipe.in_weekly_plan.exists?
    assert_not StockedItem.exists?
  end

  test "sorting by protein follows the protein list order, untagged last, then name" do
    recipes = [
      build_recipe(name: "Plain rice", protein_tags: []),
      build_recipe(name: "Omelette", protein_tags: %w[other]),
      build_recipe(name: "surf and turf", protein_tags: %w[fish beef]),
      build_recipe(name: "Burger", protein_tags: %w[beef]),
      build_recipe(name: "Roast chicken", protein_tags: %w[chicken]),
      build_recipe(name: "Bolognese", protein_tags: %w[beef pork])
    ]

    assert_equal [ "Burger", "Bolognese", "surf and turf", "Roast chicken", "Omelette", "Plain rice" ],
      Recipe.sort_by_protein(recipes).map(&:name)
  end
end
