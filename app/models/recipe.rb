class Recipe < ApplicationRecord
  PROTEIN_TAGS = %w[beef pork chicken fish eggs other].freeze

  scope :in_weekly_plan, -> { where(in_weekly_plan: true) }

  has_many :ingredients, -> { order(:id) }, dependent: :destroy, inverse_of: :recipe
  accepts_nested_attributes_for :ingredients, allow_destroy: true, reject_if: :all_blank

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
      if protein_tags.empty?
        errors.add(:protein_tags, "must include at least one protein")
      elsif (protein_tags - PROTEIN_TAGS).any?
        errors.add(:protein_tags, "contains an unknown protein")
      end
    end
end
