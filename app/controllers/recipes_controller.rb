class RecipesController < ApplicationController
  before_action :set_recipe, only: %i[ show edit update destroy ]

  # GET /recipes, or GET /recipes?in_weekly_plan=1 for the weekly plan; add sort=protein to sort by protein
  def index
    @weekly_plan_only = params[:in_weekly_plan] == "1"
    @sort = params[:sort] == "protein" ? "protein" : "name"
    @recipes = Recipe.order(:name)
    @recipes = @recipes.in_weekly_plan if @weekly_plan_only
    @recipes = Recipe.sort_by_protein(@recipes) if @sort == "protein"
    @weekly_plan_empty = !Recipe.in_weekly_plan.exists?
  end

  # GET /recipes/1
  def show
  end

  # GET /recipes/new
  def new
    @recipe = Recipe.new
    3.times { @recipe.ingredients.build }
  end

  # GET /recipes/1/edit
  def edit
  end

  # POST /recipes
  def create
    @recipe = Recipe.new(recipe_params)

    if @recipe.save
      redirect_to @recipe, notice: "Recipe was successfully created."
    else
      ensure_ingredient_row
      render :new, status: :unprocessable_content
    end
  end

  # PATCH/PUT /recipes/1
  def update
    if @recipe.update(recipe_params)
      redirect_to @recipe, notice: "Recipe was successfully updated.", status: :see_other
    else
      ensure_ingredient_row
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /recipes/1
  def destroy
    @recipe.destroy!
    redirect_to recipes_path, notice: "Recipe was successfully deleted.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_recipe
      @recipe = Recipe.includes(:ingredients).find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def recipe_params
      params.expect(recipe: [ :name, :preparation, :portions, :side_dish, protein_tags: [],
                              ingredients_attributes: [ [ :id, :name, :quantity, :unit, :_destroy ] ] ])
    end

    # A re-rendered form always offers at least one ingredient row to fill in.
    def ensure_ingredient_row
      @recipe.ingredients.build if @recipe.ingredients.reject(&:marked_for_destruction?).empty?
    end
end
