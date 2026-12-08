require "test_helper"

class WeeklyPlans::WizardsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @burger = recipe("Burger", %w[beef])
    @fries = recipe("Fries", [], side: true)
    @curry = recipe("Chicken curry", %w[chicken])
  end

  def recipe(name, tags, side: false)
    Recipe.create!(name:, portions: 1, protein_tags: tags, side_dish: side,
      ingredients_attributes: [ { name: "Salt", quantity: 1, unit: "g" } ])
  end

  def candidate_names = css_select("#wizard-candidates tbody td:first-child a").map(&:text)

  test "the recipe list links to the wizard" do
    get recipes_url

    assert_select ".list-toolbar a[href=?]", weekly_plan_wizard_path, "Weekly Wonderful Wizard"
  end

  test "with recipes already planned the wizard first asks whether to clear or add" do
    get weekly_plan_wizard_url

    assert_select "p", /You already have 1 recipe in your weekly plan/
    assert_select "form[action=?] input[name=mode][value=add]", weekly_plan_wizard_path
    assert_select "form button[data-turbo-confirm]", "Clear plan and start over"
  end

  test "with an empty plan the wizard opens on the beef step" do
    Recipe.update_all(in_weekly_plan: false)
    get weekly_plan_wizard_url

    assert_select "h1", "Pick a beef recipe"
    assert_select ".wizard-progress", "Step 1 of 10"
  end

  test "clearing at the start empties the plan and its stocked marks, then goes to beef" do
    StockedItem.create!(name: "milk", measure: "volume")

    post weekly_plan_wizard_url, params: { step: "start", mode: "clear" }

    assert_redirected_to weekly_plan_wizard_url(step: "beef")
    assert_not Recipe.in_weekly_plan.exists?
    assert_not StockedItem.exists?
  end

  test "adding at the start keeps the plan" do
    post weekly_plan_wizard_url, params: { step: "start", mode: "add" }

    assert_redirected_to weekly_plan_wizard_url(step: "beef")
    assert recipes(:tacos).reload.in_weekly_plan
  end

  test "a main step lists that protein's main dishes and a side step lists side dishes" do
    get weekly_plan_wizard_url(step: "beef")
    assert_equal [ "Burger", "Spaghetti bolognese" ], candidate_names

    get weekly_plan_wizard_url(step: "fish")
    assert_equal [ "Grilled sea bass" ], candidate_names
    assert_select "tr##{dom_id(recipes(:tacos))} .in-plan", "In plan"

    get weekly_plan_wizard_url(step: "beef_side", main: @burger.id)
    assert_select "h1", "Pick a side for Burger"
    assert_equal [ "Fries" ], candidate_names
  end

  test "picking a main adds it and moves to its side; picking the side moves to the next protein" do
    post weekly_plan_wizard_url, params: { step: "beef", recipe_id: @burger.id }
    assert @burger.reload.in_weekly_plan
    assert_redirected_to weekly_plan_wizard_url(step: "beef_side", main: @burger.id)
    assert_response :see_other

    post weekly_plan_wizard_url, params: { step: "beef_side", recipe_id: @fries.id }
    assert @fries.reload.in_weekly_plan
    assert_redirected_to weekly_plan_wizard_url(step: "chicken")
  end

  test "skipping adds nothing, and skipping a main also skips its side" do
    assert_no_changes -> { Recipe.in_weekly_plan.pluck(:id) } do
      get weekly_plan_wizard_url(step: "beef")
      assert_select "a#wizard-skip[href=?]", weekly_plan_wizard_path(step: "chicken"), "Skip"

      get weekly_plan_wizard_url(step: "beef_side")
      assert_select "a#wizard-skip[href=?]", weekly_plan_wizard_path(step: "chicken")
    end
  end

  test "empty steps say so and can still be skipped" do
    Recipe.side_dishes.destroy_all
    get weekly_plan_wizard_url(step: "pork_side")
    assert_select "p", "No side dishes yet. Mark recipes as side dishes on their edit page."
    assert_select "a#wizard-skip"

    get weekly_plan_wizard_url(step: "other")
    assert_select "p", "No other recipes yet."
  end

  test "the last pick ends on a summary of the plan" do
    post weekly_plan_wizard_url, params: { step: "other_side", recipe_id: @fries.id }
    assert_redirected_to weekly_plan_wizard_url(step: "done")

    follow_redirect!
    assert_select "#planned-recipes li a", "Fries"
    assert_select "#planned-recipes li a", "Grilled sea bass"
    assert_select "a[href=?]", shopping_list_path, "See shopping list"
  end

  test "an unknown recipe returns not found" do
    post weekly_plan_wizard_url, params: { step: "beef", recipe_id: 0 }

    assert_response :not_found
  end
end
