# Copies a recipe and opens the copy for editing.
class Recipes::DuplicatesController < ApplicationController
  # POST /recipes/1/duplicate
  def create
    copy = Recipe.includes(:ingredients).find(params.expect(:recipe_id)).duplicate!
    redirect_to edit_recipe_path(copy), notice: "Recipe duplicated. You're editing the copy.", status: :see_other
  end
end
