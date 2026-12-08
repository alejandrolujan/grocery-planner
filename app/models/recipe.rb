class Recipe < ApplicationRecord
  PROTEIN_TAGS = %w[beef pork chicken fish other].freeze

  scope :in_weekly_plan, -> { where(in_weekly_plan: true) }
  scope :side_dishes, -> { where(side_dish: true) }
  scope :main_dishes, -> { where(side_dish: false) }

  has_many :ingredients, -> { order(:id) }, dependent: :destroy, inverse_of: :recipe
  accepts_nested_attributes_for :ingredients, allow_destroy: true, reject_if: :all_blank

  # Empties the weekly plan and its shopping list stocked marks. Recipes themselves are never changed.
  def self.clear_weekly_plan!
    transaction do
      in_weekly_plan.update_all(in_weekly_plan: false, updated_at: Time.current)
      StockedItem.delete_all
    end
  end

  # A saved copy named "Copy of <name>", with its own copies of the ingredients.
  # It starts outside the weekly plan.
  def duplicate!
    Recipe.create!(
      name: "Copy of #{name}", preparation:, portions:, protein_tags:, side_dish:,
      ingredients_attributes: ingredients.map { |ingredient| ingredient.slice(:name, :quantity, :unit) }
    )
  end

  # Orders recipes by their proteins in PROTEIN_TAGS order (beef-only before beef + pork),
  # recipes with no protein last, then by name. Done in Ruby because the tags are a JSON array.
  def self.sort_by_protein(recipes)
    recipes.sort_by { |recipe| [ recipe.protein_sort_key, recipe.name.downcase ] }
  end

  def protein_sort_key
    positions = protein_tags.map { |protein| PROTEIN_TAGS.index(protein) || PROTEIN_TAGS.size }.sort
    positions.empty? ? [ PROTEIN_TAGS.size + 1 ] : positions
  end

  # Checkbox collections submit a hidden "" alongside the checked values.
  normalizes :protein_tags, with: ->(tags) { Array(tags).compact_blank.uniq }

  # Preparation is optional; a blank one is stored as nil.
  normalizes :preparation, with: ->(text) { text.strip.presence }

  validates :name, presence: true
  validates :portions, numericality: { only_integer: true, greater_than: 0 }
  validate :has_ingredients
  validate :has_valid_protein_tags

  private
    # A plain presence check would still pass when an edit marks every ingredient for removal.
    def has_ingredients
      if ingredients.reject(&:marked_for_destruction?).empty?
        errors.add(:ingredients, "must include at least one ingredient")
      end
    end

    def has_valid_protein_tags
      if (protein_tags - PROTEIN_TAGS).any?
        errors.add(:protein_tags, "contains an unknown protein")
      end
    end
end
