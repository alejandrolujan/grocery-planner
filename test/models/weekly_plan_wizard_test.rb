require "test_helper"

class WeeklyPlanWizardTest < ActiveSupport::TestCase
  def step(key) = WeeklyPlanWizard.step(key)

  def recipe(name, tags, side: false)
    Recipe.create!(name:, portions: 1, protein_tags: tags, side_dish: side,
      ingredients_attributes: [ { name: "Salt", quantity: 1, unit: "g" } ])
  end

  test "steps go beef, chicken, pork, fish, other, each followed by its side" do
    assert_equal %w[start beef beef_side chicken chicken_side pork pork_side fish fish_side other other_side done],
      WeeklyPlanWizard::STEPS
  end

  test "the wizard starts by asking about the plan only when the plan has recipes" do
    assert_equal "start", WeeklyPlanWizard.first_step.key # fixture tacos is planned

    Recipe.update_all(in_weekly_plan: false)
    assert_equal "beef", WeeklyPlanWizard.first_step.key
  end

  test "an unknown step starts at the beginning" do
    assert_equal "start", step("lamb").key
    assert_equal "start", step(nil).key
  end

  test "picking moves to the next step" do
    assert_equal "beef_side", WeeklyPlanWizard.next_after_pick(step("beef")).key
    assert_equal "chicken", WeeklyPlanWizard.next_after_pick(step("beef_side")).key
    assert_equal "done", WeeklyPlanWizard.next_after_pick(step("other_side")).key
  end

  test "skipping a main dish skips its side; skipping a side moves to the next protein" do
    assert_equal "chicken", WeeklyPlanWizard.next_after_skip(step("beef")).key
    assert_equal "chicken", WeeklyPlanWizard.next_after_skip(step("beef_side")).key
    assert_equal "done", WeeklyPlanWizard.next_after_skip(step("other")).key
  end

  test "main steps offer that protein's main dishes and side steps offer side dishes" do
    burger = recipe("Burger", %w[beef])
    surf_and_turf = recipe("Surf and turf", %w[fish beef])
    recipe("Beef stock", %w[beef], side: true)
    rice = recipe("Rice", [], side: true)

    assert_equal [ burger, recipes(:bolognese), surf_and_turf ], WeeklyPlanWizard.candidates(step("beef"))
    assert_includes WeeklyPlanWizard.candidates(step("fish")), surf_and_turf
    assert_equal [ "Beef stock", "Rice" ], WeeklyPlanWizard.candidates(step("chicken_side")).map(&:name)
    assert_includes WeeklyPlanWizard.candidates(step("beef_side")), rice
  end

  test "pick steps are numbered 1 to 10 and titled by protein" do
    assert_equal [ 1, 10 ], [ step("beef").number, step("other_side").number ]
    assert_equal WeeklyPlanWizard::PICK_STEPS, 10
    assert_equal "Pick a beef recipe", step("beef").title
    assert_equal "Pick another recipe", step("other").title
    assert_equal "Pick a side", step("pork_side").title
  end
end
