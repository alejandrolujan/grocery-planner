require "test_helper"

class StockedItemsControllerTest < ActionDispatch::IntegrationTest
  test "marking a line creates one mark, even when sent twice" do
    assert_difference "StockedItem.count", 1 do
      2.times { post stocked_items_url, params: { stocked_item: { name: "white fish", measure: "mass" } } }
    end

    assert_redirected_to shopping_list_url
    assert_response :see_other
  end

  test "an invalid mark is refused" do
    assert_no_difference "StockedItem.count" do
      post stocked_items_url, params: { stocked_item: { name: "white fish", measure: "length" } }
    end

    assert_redirected_to shopping_list_url
  end

  test "unmarking deletes the mark" do
    mark = StockedItem.create!(name: "white fish", measure: "mass")

    assert_difference "StockedItem.count", -1 do
      delete stocked_item_url(mark)
    end
    assert_redirected_to shopping_list_url
    assert_response :see_other
  end

  test "unmarking an unknown mark returns not found" do
    delete stocked_item_url(0)

    assert_response :not_found
  end
end
