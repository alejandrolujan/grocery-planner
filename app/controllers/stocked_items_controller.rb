# Marks a shopping list line as already stocked at home, or back to "need to buy".
class StockedItemsController < ApplicationController
  # POST /stocked_items
  def create
    StockedItem.create_or_find_by!(params.expect(stocked_item: [ :name, :measure ]))
    redirect_back_or_to shopping_list_path, status: :see_other
  rescue ActiveRecord::RecordInvalid
    redirect_back_or_to shopping_list_path, notice: "That item could not be marked as stocked.", status: :see_other
  end

  # DELETE /stocked_items/:id
  def destroy
    StockedItem.find(params.expect(:id)).destroy!
    redirect_back_or_to shopping_list_path, status: :see_other
  end
end
