class CreateStockedItems < ActiveRecord::Migration[8.1]
  def change
    create_table :stocked_items do |t|
      t.string :name, null: false
      t.string :measure, null: false
      t.timestamps
    end
    add_index :stocked_items, %i[ name measure ], unique: true
  end
end
