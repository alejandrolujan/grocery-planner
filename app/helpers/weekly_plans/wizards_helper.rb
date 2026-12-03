module WeeklyPlans::WizardsHelper
  # A side step also names the main dish it goes with.
  def wizard_step_path(step, main: nil)
    weekly_plan_wizard_path(step: step.key, main: (main.id if main && step.side?))
  end
end
