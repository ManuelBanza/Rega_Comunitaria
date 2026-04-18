class AddResolvedAtToPoints < ActiveRecord::Migration[8.1]
  def change
    add_column :points, :resolved_at, :datetime
  end
end
