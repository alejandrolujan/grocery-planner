require "test_helper"

class Recipes::DuplicatesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @original = recipes(:bolognese)
  end

  test "the recipe page has a Duplicate button" do
    get recipe_url(@original)

    assert_select ".actions form[action=?][method=post] button", recipe_duplicate_path(@original), "Duplicate"
  end

  test "duplicating copies the recipe and its ingredients, then opens the copy for editing" do
    @original.update!(side_dish: true, in_weekly_plan: true)

    assert_difference "Recipe.count", 1 do
      assert_difference "Ingredient.count", 2 do
        post recipe_duplicate_url(@original)
      end
    end

    copy = Recipe.find_by!(name: "Copy of Spaghetti bolognese")
    assert_redirected_to edit_recipe_url(copy)
    assert_response :see_other
    assert_equal [ @original.preparation, 4, %w[beef pork], true ],
      [ copy.preparation, copy.portions, copy.protein_tags, copy.side_dish ]
    assert_equal @original.ingredients.pluck(:name, :quantity, :unit), copy.ingredients.pluck(:name, :quantity, :unit)
    assert_not copy.in_weekly_plan

    follow_redirect!
    assert_select "input[name='recipe[name]'][value=?]", "Copy of Spaghetti bolognese"
  end

  test "the copy's ingredients are its own" do
    original_names = @original.ingredients.pluck(:name)
    post recipe_duplicate_url(@original)
    copy = Recipe.find_by!(name: "Copy of Spaghetti bolognese")

    copy.ingredients.first.update!(name: "Rigatoni")

    assert_equal original_names, @original.ingredients.reload.pluck(:name)
    assert_empty @original.ingredients.pluck(:id) & copy.ingredients.pluck(:id)
  end

  test "an unknown recipe returns not found" do
    post recipe_duplicate_url(recipe_id: 0)

    assert_response :not_found
  end
end
