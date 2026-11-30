require "test_helper"

class WeeklyPlansControllerTest < ActionDispatch::IntegrationTest
  setup do
    @bolognese = recipes(:bolognese)
    @tacos = recipes(:tacos)
  end

  test "adding a recipe puts it in the weekly plan and goes back to the referring page" do
    post recipe_weekly_plan_url(@bolognese), headers: { "Referer" => recipes_url }

    assert @bolognese.reload.in_weekly_plan
    assert_redirected_to recipes_url
    assert_response :see_other
  end

  test "adding a recipe without a referring page goes to the recipe" do
    post recipe_weekly_plan_url(@bolognese)

    assert_redirected_to recipe_url(@bolognese)
  end

  test "adding a recipe that is already planned keeps it planned" do
    post recipe_weekly_plan_url(@tacos)

    assert @tacos.reload.in_weekly_plan
    assert_redirected_to recipe_url(@tacos)
  end

  test "removing a recipe takes only that recipe out of the plan" do
    @bolognese.update!(in_weekly_plan: true)

    delete recipe_weekly_plan_url(@tacos)

    assert_not @tacos.reload.in_weekly_plan
    assert @bolognese.reload.in_weekly_plan
    assert_redirected_to recipe_url(@tacos)
  end

  test "an unknown recipe returns not found" do
    post recipe_weekly_plan_url(recipe_id: 0)

    assert_response :not_found
  end

  test "clearing empties the plan and its stocked marks without changing or deleting recipes" do
    @bolognese.update!(in_weekly_plan: true)
    StockedItem.create!(name: "white fish", measure: "mass")
    before = Recipe.order(:id).pluck(:id, :name, :portions, :preparation, :protein_tags)

    assert_no_difference [ "Recipe.count", "Ingredient.count" ] do
      delete weekly_plan_url, headers: { "Referer" => recipes_url(in_weekly_plan: 1) }
    end

    assert_not Recipe.in_weekly_plan.exists?
    assert_not StockedItem.exists?
    assert_equal before, Recipe.order(:id).pluck(:id, :name, :portions, :preparation, :protein_tags)
    assert_redirected_to recipes_url(in_weekly_plan: 1)
    assert_response :see_other
  end
end
