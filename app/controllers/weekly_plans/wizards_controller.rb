# The "Plan my week" wizard. Each page is one WeeklyPlanWizard step, named in the URL;
# each pick is added to the weekly plan straight away.
class WeeklyPlans::WizardsController < ApplicationController
  # GET /weekly_plan/wizard?step=beef_side&main=12
  def show
    @step = WeeklyPlanWizard.step(params[:step])

    if @step.start?
      @planned_count = Recipe.in_weekly_plan.count
    elsif @step.done?
      @planned = Recipe.in_weekly_plan.order(:name)
    else
      @candidates = WeeklyPlanWizard.candidates(@step)
      @main = Recipe.find_by(id: params[:main]) if @step.side?
    end
  end

  # POST /weekly_plan/wizard: the start choice (mode=clear|add) or a pick (recipe_id)
  def create
    step = WeeklyPlanWizard.step(params[:step])

    if step.start?
      Recipe.clear_weekly_plan! if params[:mode] == "clear"
      redirect_to helpers.wizard_step_path(WeeklyPlanWizard.step(WeeklyPlanWizard::PROTEINS.first)),
        notice: ("Weekly plan cleared." if params[:mode] == "clear"), status: :see_other
    elsif step.done?
      redirect_to helpers.wizard_step_path(step), status: :see_other
    else
      recipe = Recipe.find(params.expect(:recipe_id))
      recipe.update!(in_weekly_plan: true)
      redirect_to helpers.wizard_step_path(WeeklyPlanWizard.next_after_pick(step), main: recipe),
        notice: "#{recipe.name} was added to your weekly plan.", status: :see_other
    end
  end
end
