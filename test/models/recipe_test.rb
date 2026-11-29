require "test_helper"

class RecipeTest < ActiveSupport::TestCase
  def build_recipe(**overrides)
    Recipe.new({
      name: "Fish tacos",
      preparation: "Grill the fish.\nAssemble the tacos.",
      portions: 2,
      protein_tags: [ "fish" ],
      ingredients_attributes: [ { name: "White fish", unit: "400 g" } ]
    }.merge(overrides))
  end

  test "saves a recipe with all fields and its ingredients" do
    recipe = build_recipe

    assert_difference [ "Recipe.count", "Ingredient.count" ], 1 do
      assert recipe.save, recipe.errors.full_messages.to_sentence
    end
    assert_equal [ [ "White fish", "400 g" ] ], recipe.reload.ingredients.pluck(:name, :unit)
  end

  test "requires name and preparation" do
    recipe = build_recipe(name: " ", preparation: "")

    assert_not recipe.valid?
    assert recipe.errors.added?(:name, :blank)
    assert recipe.errors.added?(:preparation, :blank)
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

  test "requires each ingredient to have a name and a unit" do
    recipe = build_recipe(ingredients_attributes: [ { name: "", unit: "1 cup" }, { name: "Milk", unit: " " } ])

    assert_not recipe.valid?
    assert recipe.errors.include?(:"ingredients.name")
    assert recipe.errors.include?(:"ingredients.unit")
  end

  test "ignores all-blank ingredient rows" do
    recipe = build_recipe(ingredients_attributes: [ { name: "White fish", unit: "400 g" }, { name: "", unit: "" } ])

    assert recipe.save, recipe.errors.full_messages.to_sentence
    assert_equal 1, recipe.ingredients.count
  end

  test "requires at least one known protein tag" do
    { [] => "must include at least one protein",
      [ "" ] => "must include at least one protein",
      [ "chicken" ] => "contains an unknown protein",
      [ "fish", "chicken" ] => "contains an unknown protein" }.each do |tags, message|
      recipe = build_recipe(protein_tags: tags)

      assert_not recipe.valid?, "protein_tags #{tags.inspect} should be invalid"
      assert_includes recipe.errors[:protein_tags], message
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

  test "destroying a recipe deletes its ingredients" do
    assert_difference "Ingredient.count", -2 do
      recipes(:bolognese).destroy!
    end
  end
end
