# Clears the weekly plan. Recipes themselves are never changed or deleted here.
class WeeklyPlansController < ApplicationController
  # DELETE /weekly_plan
  def destroy
    Recipe.in_weekly_plan.update_all(in_weekly_plan: false, updated_at: Time.current)
    redirect_back_or_to recipes_path, notice: "Weekly plan cleared.", status: :see_other
  end
end
