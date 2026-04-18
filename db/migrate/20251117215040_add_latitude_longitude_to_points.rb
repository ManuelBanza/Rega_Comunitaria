class AddLatitudeLongitudeToPoints < ActiveRecord::Migration[8.1]
  def change
    add_column :points, :latitude, :decimal, precision: 10, scale: 6
    add_column :points, :longitude, :decimal, precision: 10, scale: 6

    add_index :points, [:latitude, :longitude]
  end
end
