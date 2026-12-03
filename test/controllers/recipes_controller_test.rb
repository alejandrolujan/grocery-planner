require "test_helper"

class RecipesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @recipe = recipes(:bolognese)
  end

  test "index lists recipe names with their protein tags" do
    get root_url

    assert_response :success
    assert_select "#recipes a[href=?]", recipe_path(@recipe), text: "Spaghetti bolognese"
    assert_select "#recipes tr##{ActionView::RecordIdentifier.dom_id(@recipe)} .pill", 2
    assert_select "#recipes .pill.pill-beef", "beef"
    assert_select "#recipes .pill.pill-pork", "pork"
  end

  test "every page has a top bar linking to the recipe list" do
    [ root_url, new_recipe_url, recipe_url(@recipe), edit_recipe_url(@recipe) ].each do |url|
      get url
      assert_select "header.topbar nav a[href=?]", recipes_path, text: "Recipe List"
      assert_select "header.topbar nav a[href=?]", shopping_list_path, text: "Shopping List"
    end
  end

  test "index shows whether each recipe is in the weekly plan, with the matching button" do
    get recipes_url

    assert_select "th", "In weekly plan"
    assert_select "tr##{dom_id(recipes(:bolognese))} .plan-status", "No"
    assert_select "tr##{dom_id(recipes(:bolognese))} form[action=?][method=post]:not(:has(input[name=_method]))",
      recipe_weekly_plan_path(recipes(:bolognese)) do
      assert_select "button", "Add to plan"
    end
    assert_select "tr##{dom_id(recipes(:tacos))} .plan-status", "Yes"
    assert_select "tr##{dom_id(recipes(:tacos))} form[action=?]", recipe_weekly_plan_path(recipes(:tacos)) do
      assert_select "input[name=_method][value=delete]"
      assert_select "button", "Remove from plan"
    end
  end

  test "the list sorts by name by default and by protein on request" do
    Recipe.create!(name: "Apple pie", portions: 1, protein_tags: [],
      ingredients_attributes: [ { name: "Apples", quantity: 4 } ])
    Recipe.create!(name: "Fish pie", portions: 1, protein_tags: %w[fish],
      ingredients_attributes: [ { name: "Cod", quantity: 400, unit: "g" } ])
    names = -> { css_select("#recipes tbody tr td:first-child a").map(&:text) }

    get recipes_url
    assert_equal [ "Apple pie", "Fish pie", "Grilled sea bass", "Spaghetti bolognese" ], names.call
    assert_select "th[aria-sort=ascending] a", "Name"

    get recipes_url(sort: "protein")
    assert_equal [ "Spaghetti bolognese", "Fish pie", "Grilled sea bass", "Apple pie" ], names.call
    assert_select "th[aria-sort=ascending] a", "Protein"
    assert_select "th a[href=?]", recipes_path, "Name"
  end

  test "switching between all recipes and the weekly plan keeps the protein sort" do
    get recipes_url(sort: "protein", in_weekly_plan: 1)

    assert_select "#recipes tbody tr", 1
    assert_select ".filters a[href=?]", recipes_path(sort: "protein"), "All recipes"
    assert_select "th a[href=?]", recipes_path(in_weekly_plan: 1), "Name"
  end

  test "the weekly plan filter shows only planned recipes" do
    get recipes_url(in_weekly_plan: 1)

    assert_response :success
    assert_select "h1", "Weekly plan"
    assert_select "#recipes tbody tr", 1
    assert_select "#recipes", text: /Grilled sea bass/
    assert_select "#recipes", text: /Spaghetti bolognese/, count: 0
    assert_select ".filters a[aria-current=page]", "In my weekly plan"
  end

  test "an empty weekly plan says so and offers no clear button" do
    recipes(:tacos).update!(in_weekly_plan: false)

    get recipes_url(in_weekly_plan: 1)
    assert_select "p", /Your weekly plan is empty\./
    assert_select "form[action=?]", weekly_plan_path, count: 0

    get recipes_url
    assert_select "form[action=?]", weekly_plan_path, count: 0
  end

  test "a non-empty weekly plan offers a confirmed clear button" do
    get recipes_url

    assert_select "form[action=?]", weekly_plan_path do
      assert_select "input[name=_method][value=delete]"
      assert_select "button[data-turbo-confirm]", "Clear weekly plan"
    end
  end

  test "the top bar marks Weekly Plan or Recipe List as the current page" do
    get recipes_url(in_weekly_plan: 1)
    assert_select "header.topbar a[href=?]", recipes_path(in_weekly_plan: 1), text: "Weekly Plan"
    assert_select "header.topbar a[aria-current=page]", "Weekly Plan"

    get recipes_url
    assert_select "header.topbar a[aria-current=page]", "Recipe List"

    get recipe_url(@recipe)
    assert_select "header.topbar a[aria-current=page]", "Recipe List"
  end

  test "show displays weekly plan membership with the matching button" do
    get recipe_url(recipes(:tacos))
    assert_select "#weekly-plan-status", "Yes"
    assert_select ".actions button", "Remove from plan"

    get recipe_url(@recipe)
    assert_select "#weekly-plan-status", "No"
    assert_select ".actions button", "Add to plan"
  end

  test "editing a recipe never changes its weekly plan membership" do
    tacos = recipes(:tacos)

    patch recipe_url(tacos), params: { recipe: { name: "Sea bass tacos", in_weekly_plan: "0" } }

    assert_redirected_to recipe_url(tacos)
    assert_equal "Sea bass tacos", tacos.reload.name
    assert tacos.in_weekly_plan
  end

  test "index says when there are no recipes" do
    Recipe.destroy_all
    get recipes_url

    assert_response :success
    assert_select "p", text: "No recipes yet."
  end

  test "show displays every field" do
    get recipe_url(@recipe)

    assert_response :success
    assert_select "h1", "Spaghetti bolognese"
    assert_select "dd", "4"
    assert_select "dd .pill.pill-beef", "beef"
    assert_select "dd .pill.pill-pork", "pork"
    assert_select "#ingredients li", 2
    assert_select "#ingredients li", "Spaghetti — 500 g"
    assert_select "#ingredients li", "Minced beef — 300 g"
    assert_select "#preparation p", /Brown the meat\.\s*Simmer with tomatoes for an hour\./
    assert_select "#preparation p br", 1
    assert_select "a[href=?]", edit_recipe_path(@recipe)
    assert_select "form[action=?] button[data-turbo-confirm]", recipe_path(@recipe)
  end

  test "a recipe without preparation saves and its page has no preparation section" do
    post recipes_url, params: { recipe: {
      name: "Boiled eggs", portions: "1", preparation: "", protein_tags: [ "other" ],
      ingredients_attributes: { "0" => { name: "Eggs", quantity: "2", unit: "" } }
    } }

    recipe = Recipe.find_by!(name: "Boiled eggs")
    assert_nil recipe.preparation
    follow_redirect!
    assert_select "h2", text: "Preparation", count: 0
    assert_select "#preparation", count: 0
  end

  test "a recipe without protein saves and shows None in the list and on its page" do
    post recipes_url, params: { recipe: {
      name: "Rice", portions: "2", protein_tags: [ "" ],
      ingredients_attributes: { "0" => { name: "Rice", quantity: "1", unit: "cups" } }
    } }

    recipe = Recipe.find_by!(name: "Rice")
    assert_equal [], recipe.protein_tags
    follow_redirect!
    assert_select "dd", "None"

    get recipes_url
    assert_select "tr##{dom_id(recipe)} td", "None"
  end

  test "a recipe can be marked as a side dish and unmarked again" do
    post recipes_url, params: { recipe: {
      name: "Steamed broccoli", portions: "2", side_dish: "1", protein_tags: [ "" ],
      ingredients_attributes: { "0" => { name: "Broccoli", quantity: "1", unit: "" } }
    } }
    recipe = Recipe.find_by!(name: "Steamed broccoli")
    assert recipe.side_dish

    get edit_recipe_url(recipe)
    assert_select "input[type=checkbox][name='recipe[side_dish]'][checked]"

    patch recipe_url(recipe), params: { recipe: { side_dish: "0" } }
    assert_not recipe.reload.side_dish
  end

  test "the form asks for confirmation when no protein is checked" do
    get new_recipe_url

    assert_select "form[data-controller=protein-confirm][data-action='submit->protein-confirm#confirm']" \
      "[data-protein-confirm-message-value=?]", "This recipe has no protein. Save it anyway?"
    assert_select "input[type=checkbox][data-protein-confirm-target=tag]", Recipe::PROTEIN_TAGS.size
    assert_select "input[type=checkbox][name='recipe[side_dish]'][data-protein-confirm-target=side]"
  end

  test "new renders protein checkboxes and ingredient inputs" do
    get new_recipe_url

    assert_response :success
    Recipe::PROTEIN_TAGS.each do |tag|
      assert_select "label.pill-option.pill-#{tag} input[type=checkbox][name='recipe[protein_tags][]'][value=?]", tag
    end
    assert_select "input[name='recipe[ingredients_attributes][0][name]']"
    assert_select "input[type=number][name='recipe[ingredients_attributes][0][quantity]']"
    assert_select "select[name='recipe[ingredients_attributes][0][unit]'] option", Ingredient::UNITS.size + 1
    assert_select "template input[name='recipe[ingredients_attributes][NEW_INGREDIENT][name]']"
    assert_select "button[data-action='ingredients#add']", "Add ingredients"
  end

  test "create saves the recipe with its ingredients and ignores blank rows" do
    assert_difference "Recipe.count", 1 do
      assert_difference "Ingredient.count", 2 do
        post recipes_url, params: { recipe: {
          name: "Fish tacos", portions: "2", preparation: "Grill.\nAssemble.",
          protein_tags: [ "", "fish" ],
          ingredients_attributes: {
            "0" => { name: "White fish", quantity: "400", unit: "g" },
            "1" => { name: "Tortillas", quantity: "8", unit: "" },
            "2" => { name: "", quantity: "", unit: "" }
          }
        } }
      end
    end

    recipe = Recipe.find_by!(name: "Fish tacos")
    assert_redirected_to recipe_url(recipe)
    assert_equal [ "fish" ], recipe.protein_tags
    assert_equal [ [ "White fish", 400, "g" ], [ "Tortillas", 8, nil ] ], recipe.ingredients.pluck(:name, :quantity, :unit)

    follow_redirect!
    assert_select "#ingredients li", "White fish — 400 g"
    assert_select "#ingredients li", "Tortillas — 8"
  end

  test "create with invalid input saves nothing and shows the errors" do
    assert_no_difference [ "Recipe.count", "Ingredient.count" ] do
      post recipes_url, params: { recipe: {
        name: "Fish tacos", portions: "2", preparation: "Grill.",
        protein_tags: [ "", "lamb" ],
        ingredients_attributes: { "0" => { name: "", quantity: "", unit: "" } }
      } }
    end

    assert_response :unprocessable_content
    assert_select "#error_explanation li", "Protein tags contains an unknown protein"
    assert_select "#error_explanation li", "Ingredients must include at least one ingredient"
    assert_select "input[name='recipe[name]'][value=?]", "Fish tacos"
    assert_select "input[name='recipe[ingredients_attributes][0][name]']"
  end

  test "edit pre-fills the saved recipe and ingredients" do
    get edit_recipe_url(@recipe)

    assert_response :success
    assert_select "input[name='recipe[name]'][value=?]", "Spaghetti bolognese"
    assert_select "input[type=checkbox][value=beef][checked]"
    assert_select "input[type=checkbox][value=fish]:not([checked])"
    assert_select ".ingredient input[name$='[id]']", 2
    assert_select ".ingredient input[value=?]", "Minced beef"
    assert_select ".ingredient input[name$='[quantity]'][value=?]", "300"
    assert_select ".ingredient select[name$='[unit]'] option[selected]", "g"
  end

  test "update changes fields and adds, changes and removes ingredients" do
    spaghetti = ingredients(:spaghetti)
    mince = ingredients(:mince)

    patch recipe_url(@recipe), params: { recipe: {
      name: "Veggie bolognese", portions: "6", preparation: "Simmer.",
      protein_tags: [ "", "other" ],
      ingredients_attributes: {
        "0" => { id: spaghetti.id, name: "Spaghetti", quantity: "0.6", unit: "kg", _destroy: "0" },
        "1" => { id: mince.id, name: "Minced beef", quantity: "300", unit: "g", _destroy: "1" },
        "2" => { name: "Lentils", quantity: "250", unit: "g", _destroy: "0" }
      }
    } }

    assert_redirected_to recipe_url(@recipe)
    @recipe.reload
    assert_equal [ "Veggie bolognese", 6, "Simmer.", [ "other" ] ],
      [ @recipe.name, @recipe.portions, @recipe.preparation, @recipe.protein_tags ]
    assert_equal [ [ "Spaghetti", BigDecimal("0.6"), "kg" ], [ "Lentils", 250, "g" ] ],
      @recipe.ingredients.pluck(:name, :quantity, :unit)
    assert_not Ingredient.exists?(mince.id)
  end

  test "update with invalid input leaves the saved recipe unchanged" do
    patch recipe_url(@recipe), params: { recipe: { name: "", portions: "8" } }

    assert_response :unprocessable_content
    assert_select "#error_explanation li", "Name can't be blank"
    @recipe.reload
    assert_equal [ "Spaghetti bolognese", 4 ], [ @recipe.name, @recipe.portions ]
  end

  test "update cannot change another recipe's ingredients" do
    other = Recipe.create!(name: "Other", portions: 1, preparation: "x", protein_tags: [ "other" ],
                           ingredients_attributes: [ { name: "Rice", quantity: 1, unit: "cups" } ])

    patch recipe_url(@recipe), params: { recipe: {
      ingredients_attributes: { "0" => { id: other.ingredients.first.id, name: "Hacked", quantity: "1" } }
    } }

    assert_response :not_found
    assert_equal "Rice", other.ingredients.first.reload.name
  end

  test "destroy deletes the recipe and its ingredients" do
    assert_difference "Recipe.count", -1 do
      assert_difference "Ingredient.count", -2 do
        delete recipe_url(@recipe)
      end
    end

    assert_redirected_to recipes_url
    assert_response :see_other
  end
end
