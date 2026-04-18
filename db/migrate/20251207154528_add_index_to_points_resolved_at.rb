class AddIndexToPointsResolvedAt < ActiveRecord::Migration[8.1]
  def change
    add_index :points, :resolved_at
  end
end
