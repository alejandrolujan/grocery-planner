# Clears the weekly plan and its shopping list stocked marks. Recipes themselves are never changed or deleted here.
class WeeklyPlansController < ApplicationController
  # DELETE /weekly_plan
  def destroy
    Recipe.clear_weekly_plan!
    redirect_back_or_to recipes_path, notice: "Weekly plan cleared.", status: :see_other
  end
end
