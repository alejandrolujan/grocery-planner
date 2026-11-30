class ShoppingListsController < ApplicationController
  # GET /shopping_list and /shopping_list.txt
  def show
    @shopping_list = ShoppingList.new

    respond_to do |format|
      format.html
      format.text do
        send_data @shopping_list.to_text(Date.current),
          filename: "shopping-list-#{Date.current.iso8601}.txt",
          type: "text/plain; charset=utf-8", disposition: "attachment"
      end
    end
  end
end
