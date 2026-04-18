class ChangePointsToUseReferences < ActiveRecord::Migration[8.1]
  def change
    # Remove the old enum columns
    remove_column :points, :theme, :string
    remove_column :points, :portfolio, :string

    # Add references to theme and portfolio
    add_reference :points, :theme, null: false, foreign_key: true
    add_reference :points, :portfolio, null: false, foreign_key: true

    # Add indexes for better performance
    add_index :points, [:theme_id, :created_at]
    add_index :points, [:portfolio_id, :created_at]
  end
end
