# Clears the weekly plan and its shopping list stocked marks. Recipes themselves are never changed or deleted here.
class WeeklyPlansController < ApplicationController
  # DELETE /weekly_plan
  def destroy
    Recipe.in_weekly_plan.update_all(in_weekly_plan: false, updated_at: Time.current)
    StockedItem.delete_all
    redirect_back_or_to recipes_path, notice: "Weekly plan cleared.", status: :see_other
  end
end
