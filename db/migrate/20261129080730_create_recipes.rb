class CreateRecipes < ActiveRecord::Migration[8.1]
  def change
    create_table :recipes do |t|
      t.string :name, null: false
      t.text :preparation, null: false
      t.integer :portions, null: false
      t.json :protein_tags, null: false, default: []

      t.timestamps
    end
  end
end
