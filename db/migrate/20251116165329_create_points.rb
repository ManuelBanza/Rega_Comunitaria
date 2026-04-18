class CreatePoints < ActiveRecord::Migration[8.1]
  def change
    create_table :points do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false, limit: 255
      t.text :description
      t.string :theme, null: false
      t.string :portfolio, null: false

      t.timestamps
    end

    add_index :points, :theme
    add_index :points, :portfolio
    add_index :points, [:user_id, :created_at]
    add_index :points, :created_at
  end
end
