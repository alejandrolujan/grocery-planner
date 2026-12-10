class ShoppingListsController < ApplicationController
  # GET /shopping_list, /shopping_list.txt (human-friendly) and /shopping_list.txt?style=import
  def show
    @shopping_list = ShoppingList.new

    respond_to do |format|
      format.html
      format.text do
        if params[:style] == "import"
          download @shopping_list.to_import_text, "shopping-list-import-#{Date.current.iso8601}.txt"
        else
          download @shopping_list.to_text(Date.current), "shopping-list-#{Date.current.iso8601}.txt"
        end
      end
    end
  end

  private
    def download(text, filename)
      send_data text, filename:, type: "text/plain; charset=utf-8", disposition: "attachment"
    end
end
