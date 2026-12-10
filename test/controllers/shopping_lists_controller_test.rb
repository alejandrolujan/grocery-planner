require "test_helper"

class ShoppingListsControllerTest < ActionDispatch::IntegrationTest
  setup do
    Recipe.create!(name: "Zander soup", portions: 2, preparation: "Boil.", protein_tags: [ "fish" ], in_weekly_plan: true,
      ingredients_attributes: [ { name: "white fish", quantity: 100, unit: "g" } ])
  end

  test "lists merged ingredients of planned recipes only" do
    get shopping_list_url

    assert_response :success
    assert_select "#shopping-list tbody tr", 1
    assert_select "#item-mass-white-fish td", "White fish"
    assert_select "#item-mass-white-fish td", "500 g"
    assert_select "#shopping-list", text: /Spaghetti/, count: 0
    assert_select "#item-mass-white-fish .stocked-status", "No"
    assert_select "#item-mass-white-fish form[action=?] button", stocked_items_path, "Mark stocked"
    assert_select "a[href=?]", shopping_list_path(format: :txt), "😎 Download"
    assert_select "a[href=?]", shopping_list_path(format: :txt, style: "import"), "🤖 Import"
  end

  test "a marked line shows as stocked with a button to undo" do
    post stocked_items_url, params: { stocked_item: { name: "white fish", measure: "mass" } }
    get shopping_list_url

    assert_select "tr.stocked#item-mass-white-fish .stocked-status", "Yes"
    assert_select "#item-mass-white-fish form input[name=_method][value=delete]"
    assert_select "#item-mass-white-fish button", "Need to buy"
  end

  test "the text download lists the same lines, moving stocked ones to their own section" do
    travel_to Date.new(2026, 11, 30) do
      get shopping_list_url(format: :txt)

      assert_equal "text/plain; charset=utf-8", response.media_type + "; charset=" + response.charset
      assert_match(/attachment; filename="shopping-list-2026-11-30.txt"/, response.headers["Content-Disposition"])
      assert_includes response.body, "To buy\n- White fish: 500 g"

      StockedItem.create!(name: "White fish", measure: "mass")
      get shopping_list_url(format: :txt)
      assert_includes response.body, "Already at home\n- White fish: 500 g"
      assert_not_includes response.body, "To buy"
    end
  end

  test "the import download lists only what to buy, one M-prefixed line each, with nothing else" do
    StockedItem.create!(name: "white fish", measure: "mass")
    Recipe.create!(name: "Rice bowl", portions: 1, protein_tags: [], in_weekly_plan: true,
      ingredients_attributes: [ { name: "Rice", quantity: 1, unit: "cups" }, { name: "Eggs", quantity: 2 } ])

    travel_to Date.new(2026, 12, 10) do
      get shopping_list_url(format: :txt, style: "import")
    end

    assert_equal "text/plain", response.media_type
    assert_match(/attachment; filename="shopping-list-import-2026-12-10.txt"/, response.headers["Content-Disposition"])
    assert_equal "M Eggs: 2\nM Rice: 1 cups\n", response.body
  end

  test "an empty plan says so and offers no download" do
    Recipe.update_all(in_weekly_plan: false)
    get shopping_list_url

    assert_select "p", /Your weekly plan is empty\./
    assert_select "a[href=?]", shopping_list_path(format: :txt), count: 0
    assert_select "a[href=?]", shopping_list_path(format: :txt, style: "import"), count: 0
  end

  test "the top bar links to the shopping list and marks it current there" do
    get shopping_list_url

    assert_select "header.topbar a[aria-current=page][href=?]", shopping_list_path, "Shopping List"
  end
end
