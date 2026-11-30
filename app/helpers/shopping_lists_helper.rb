module ShoppingListsHelper
  def stocked_status(item)
    item.stocked? ? "Yes" : "No"
  end

  # One button whose label always matches whether the line is marked as stocked.
  def stocked_button(item)
    if item.stocked?
      button_to "Need to buy", stocked_item_path(item.stocked_item), method: :delete, class: "button button-quiet"
    else
      button_to "Mark stocked", stocked_items_path, params: { stocked_item: { name: item.key, measure: item.measure } },
        class: "button button-secondary"
    end
  end

  def shopping_item_dom_id(item)
    "item-#{item.measure}-#{item.key.parameterize}"
  end
end
