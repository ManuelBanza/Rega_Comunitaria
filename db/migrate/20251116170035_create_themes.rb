class CreateThemes < ActiveRecord::Migration[8.1]
  def change
    create_table :themes do |t|
      t.string :name, null: false, limit: 100
      t.text :description
      t.string :color, limit: 7 # hex color codes
      t.boolean :active, default: true, null: false

      t.timestamps
    end

    add_index :themes, :name, unique: true
    add_index :themes, :active
  end
end
