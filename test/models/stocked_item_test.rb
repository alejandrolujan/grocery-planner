require "test_helper"

class StockedItemTest < ActiveSupport::TestCase
  test "the name is stored normalised" do
    assert_equal "olive oil", StockedItem.create!(name: "  Olive   OIL ", measure: "volume").name
  end

  test "a measure must be mass, volume or count" do
    assert_not StockedItem.new(name: "milk", measure: "length").valid?
  end

  test "the same line cannot be marked twice" do
    StockedItem.create!(name: "milk", measure: "volume")

    assert_raises(ActiveRecord::RecordNotUnique) { StockedItem.create!(name: "Milk", measure: "volume") }
  end
end
