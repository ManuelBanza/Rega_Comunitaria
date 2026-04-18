class AddSlugToPoints < ActiveRecord::Migration[8.1]
  def up
    add_column :points, :slug, :string, limit: 21
    add_index :points, :slug, unique: true

    # Generate slugs for existing records
    Point.reset_column_information
    Point.find_each do |point|
      point.update_column(:slug, OpaqueId.generate(size: 8))
    end
  end

  def down
    remove_index :points, :slug
    remove_column :points, :slug
  end
end
