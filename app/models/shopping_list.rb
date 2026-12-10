# What to buy for the weekly plan, computed from the planned recipes' ingredients on every read.
# Ingredients merge into one line when their names match case-insensitively and their units
# measure the same thing (mass, volume, or a plain count).
class ShoppingList
  BASE_UNITS = { mass: "g", volume: "ml" }.freeze
  LARGE_UNITS = { mass: "kg", volume: "l" }.freeze

  Item = Data.define(:key, :name, :measure, :quantity, :unit, :stocked_item) do
    def stocked? = !stocked_item.nil?

    # "4 cups", "1.1 kg", or "6" for a counted item.
    def amount
      quantity_text = ActiveSupport::NumberHelper.number_to_rounded(quantity, precision: 3, strip_insignificant_zeros: true)
      [ quantity_text, unit ].compact.join(" ")
    end
  end

  def self.normalize_name(name)
    name.squish.downcase
  end

  def items
    @items ||= build_items
  end

  def empty? = items.empty?
  def to_buy = items.reject(&:stocked?)
  def stocked = items.select(&:stocked?)

  # Only what to buy, one "M <name>: <amount>" line each, with no header or footer, for importing
  # into another app. Empty when there is nothing to buy.
  def to_import_text
    to_buy.map { |item| "M #{item.name}: #{item.amount}\n" }.join
  end

  def to_text(date)
    lines = [ "Shopping list — #{date.iso8601}", "" ]
    if empty?
      lines << "Your weekly plan is empty."
    else
      { "To buy" => to_buy, "Already at home" => stocked }.each do |title, section|
        next if section.empty?
        lines << title
        lines.concat(section.map { |item| "- #{item.name}: #{item.amount}" })
        lines << ""
      end
    end
    lines.join("\n").strip + "\n"
  end

  private
    def build_items
      ingredients = Recipe.in_weekly_plan.order(:name).includes(:ingredients).flat_map(&:ingredients)
      marks = StockedItem.all.index_by { |mark| [ mark.name, mark.measure ] }

      groups = ingredients.group_by { |ingredient| [ self.class.normalize_name(ingredient.name), Ingredient.measure_for(ingredient.unit) ] }
      items = groups.map do |(key, measure), group|
        quantity, unit = total(group, measure)
        Item.new(key:, name: group.first.name.squish, measure: measure.to_s, quantity:, unit:,
                 stocked_item: marks[[ key, measure.to_s ]])
      end
      items.sort_by { |item| item.key }
    end

    # Keeps a shared unit (1 cups + 3 cups = 4 cups); otherwise converts to g or ml,
    # shown as kg or l from 1000 up.
    def total(group, measure)
      units = group.map(&:unit).uniq
      return [ group.sum(&:quantity), units.first ] if units.size == 1

      base = group.sum { |ingredient| ingredient.quantity * Ingredient.factor_for(ingredient.unit) }
      if base >= 1000
        [ (base / 1000).round(2), LARGE_UNITS.fetch(measure) ]
      else
        [ base.round(2), BASE_UNITS.fetch(measure) ]
      end
    end
end
