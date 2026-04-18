class AddPolygonCoordinatesToPoints < ActiveRecord::Migration[8.1]
  def change
    add_column :points, :geometry_coordinates, :text
    add_column :points, :geometry_type, :string, default: "point", null: false
    add_check_constraint :points,
      "geometry_type IN ('point', 'polygon', 'line')",
      name: "chk_points_geometry_type"
  end
end
