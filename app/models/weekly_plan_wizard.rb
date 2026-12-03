# The "Plan my week" wizard: a fixed sequence of steps that each add one recipe to the weekly plan.
# It keeps no state of its own; the current step travels in the URL and picks are saved as they happen.
module WeeklyPlanWizard
  # The wizard's own order, as requested; it differs from Recipe::PROTEIN_TAGS on purpose.
  PROTEINS = %w[beef chicken pork fish other].freeze
  STEPS = [ "start", *PROTEINS.flat_map { |protein| [ protein, "#{protein}_side" ] }, "done" ].freeze
  PICK_STEPS = STEPS.size - 2

  Step = Data.define(:key) do
    def start? = key == "start"
    def done? = key == "done"
    def side? = key.end_with?("_side")
    def protein = key.delete_suffix("_side")
    def index = STEPS.index(key)
    # 1 to PICK_STEPS for the pick steps.
    def number = index

    def title
      side? ? "Pick a side" : "Pick #{protein == "other" ? "another" : "a #{protein}"} recipe"
    end
  end

  module_function

  # An unknown or missing key starts at the beginning.
  def step(key)
    STEPS.include?(key) ? Step.new(key:) : first_step
  end

  # Asking whether to clear or add is pointless when the plan is empty.
  def first_step
    Step.new(key: Recipe.in_weekly_plan.exists? ? "start" : PROTEINS.first)
  end

  # Main steps offer that protein's non-side recipes; side steps offer the side dishes.
  def candidates(step)
    if step.side?
      Recipe.side_dishes.order(:name).to_a
    else
      Recipe.main_dishes.order(:name).select { |recipe| recipe.protein_tags.include?(step.protein) }
    end
  end

  def next_after_pick(step)
    Step.new(key: STEPS[step.index + 1])
  end

  # Skipping a main dish also skips its side.
  def next_after_skip(step)
    Step.new(key: STEPS[step.index + (step.side? ? 1 : 2)])
  end
end
