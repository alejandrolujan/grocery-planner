require "test_helper"

class ShoppingListTest < ActiveSupport::TestCase
  setup do
    Recipe.update_all(in_weekly_plan: false)
  end

  def plan(name, *ingredients)
    Recipe.create!(name:, portions: 1, preparation: "x", protein_tags: [ "other" ], in_weekly_plan: true,
      ingredients_attributes: ingredients.map { |n, q, u| { name: n, quantity: q, unit: u } })
  end

  def lines
    ShoppingList.new.items.map { |item| [ item.name, item.amount ] }
  end

  test "only recipes in the weekly plan contribute" do
    plan "A", [ "Rice", 1, "cups" ]

    assert_equal [ [ "Rice", "1 cups" ] ], lines
  end

  test "names merge case-insensitively and a shared unit is kept" do
    plan "A", [ "Milk", 1, "cups" ]
    plan "B", [ "milk ", 3, "cups" ], [ "MILK", "0.5", "cups" ]

    assert_equal [ [ "Milk", "4.5 cups" ] ], lines
  end

  test "mixed volume units are added in ml" do
    plan "A", [ "Milk", 1, "cups" ]
    plan "B", [ "Milk", 200, "ml" ]

    assert_equal [ [ "Milk", "436.59 ml" ] ], lines
  end

  test "mixed mass units are added in g, or kg from 1000 g" do
    plan "A", [ "Flour", 600, "g" ], [ "Salt", 500, "mg" ]
    plan "B", [ "Flour", "0.5", "kg" ], [ "Salt", 1, "g" ]

    assert_equal [ [ "Flour", "1.1 kg" ], [ "Salt", "1.5 g" ] ], lines
  end

  test "counted ingredients never merge with measured ones" do
    plan "A", [ "Eggs", 4, nil ], [ "Eggs", 2, nil ]
    plan "B", [ "Eggs", 1, "tbsp" ]

    assert_equal [ [ "Eggs", "1 tbsp" ], [ "Eggs", "6" ] ], lines.sort
  end

  test "a stocked mark flags only its matching line" do
    plan "A", [ "Eggs", 4, nil ], [ "Eggs", 1, "tbsp" ], [ "Milk", 1, "l" ]
    StockedItem.create!(name: "eggs", measure: "count")

    list = ShoppingList.new
    assert_equal [ [ "Eggs", "4" ] ], list.stocked.map { |item| [ item.name, item.amount ] }
    assert_equal [ [ "Eggs", "1 tbsp" ], [ "Milk", "1 l" ] ], list.to_buy.map { |item| [ item.name, item.amount ] }
  end

  test "the text lists what to buy, then what is already at home" do
    plan "A", [ "Milk", 1, "cups" ], [ "Salt", 1, "tsp" ]
    StockedItem.create!(name: "salt", measure: "volume")

    assert_equal <<~TEXT, ShoppingList.new.to_text(Date.new(2026, 11, 30))
      Shopping list — 2026-11-30

      To buy
      - Milk: 1 cups

      Already at home
      - Salt: 1 tsp
    TEXT
  end

  test "a line is named after its first spelling, taking recipes in name order" do
    plan "B", [ "MILK", 1, "l" ]
    plan "A", [ "milk", 1, "l" ]

    assert_equal [ [ "milk", "2 l" ] ], lines
  end

  test "the import text has one M line per item to buy and nothing when everything is stocked" do
    plan "A", [ "Milk", 1, "cups" ], [ "Salt", 1, "tsp" ]
    StockedItem.create!(name: "salt", measure: "volume")
    assert_equal "M Milk: 1 cups\n", ShoppingList.new.to_import_text

    StockedItem.create!(name: "milk", measure: "volume")
    assert_equal "", ShoppingList.new.to_import_text
  end

  test "the text says when the plan is empty" do
    assert_equal "Shopping list — 2026-11-30\n\nYour weekly plan is empty.\n", ShoppingList.new.to_text(Date.new(2026, 11, 30))
  end
end
