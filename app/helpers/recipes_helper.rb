module RecipesHelper
  # Each protein tag as a coloured pill; colours live in application.css (.pill-beef, ...).
  def protein_pills(tags)
    tag.span(safe_join(tags.map { |protein| tag.span(protein, class: "pill pill-#{protein}") }), class: "pills")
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
