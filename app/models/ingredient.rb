class Ingredient < ApplicationRecord
  belongs_to :recipe

  validates :name, :unit, presence: true
end
