# Adds one recipe to, or removes it from, the weekly plan.
class Recipes::WeeklyPlansController < ApplicationController
  before_action :set_recipe

  # POST /recipes/1/weekly_plan
  def create
    @recipe.update!(in_weekly_plan: true)
    redirect_back_or_to @recipe, notice: "#{@recipe.name} was added to your weekly plan.", status: :see_other
  end

  # DELETE /recipes/1/weekly_plan
  def destroy
    @recipe.update!(in_weekly_plan: false)
    redirect_back_or_to @recipe, notice: "#{@recipe.name} was removed from your weekly plan.", status: :see_other
  end

  private
    def set_recipe
      @recipe = Recipe.find(params.expect(:recipe_id))
    end
end
