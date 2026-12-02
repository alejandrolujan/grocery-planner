module RecipesHelper
  # Each protein tag as a coloured pill; colours live in application.css (.pill-beef, ...).
  def protein_pills(tags)
    return tag.span("None", class: "muted") if tags.empty?

    tag.span(safe_join(tags.map { |protein| tag.span(protein, class: "pill pill-#{protein}") }), class: "pills")
  end

  # One button whose label always matches whether the recipe is in the weekly plan.
  def weekly_plan_button(recipe)
    if recipe.in_weekly_plan
      button_to "Remove from plan", recipe_weekly_plan_path(recipe), method: :delete, class: "button button-quiet"
    else
      button_to "Add to plan", recipe_weekly_plan_path(recipe), class: "button button-secondary"
    end
  end

  # The recipe list URL for a filter and sort, leaving out defaults so the plain list stays /recipes.
  def recipe_list_path(weekly_plan_only:, sort:)
    recipes_path(in_weekly_plan: (1 if weekly_plan_only), sort: (sort unless sort == "name"))
  end

  # A column header that sorts the recipe list by that column, marked when it is the current sort.
  def sort_header(label, sort)
    current = @sort == sort
    tag.th(aria: { sort: (current ? "ascending" : nil) }) do
      link_to label, recipe_list_path(weekly_plan_only: @weekly_plan_only, sort:),
        class: [ "sort-link", ("current" if current) ]
    end
  end

  def weekly_plan_status(recipe)
    recipe.in_weekly_plan ? "Yes" : "No"
  end

  # 500, 0.5 or 1.25: no trailing zeros.
  def ingredient_quantity(ingredient)
    number_with_precision(ingredient.quantity, precision: 3, strip_insignificant_zeros: true)
  end

  # "500 g", "0.5 cups", or "4" when the ingredient has no unit.
  def ingredient_amount(ingredient)
    [ ingredient_quantity(ingredient), ingredient.unit ].compact.join(" ")
  end
end
