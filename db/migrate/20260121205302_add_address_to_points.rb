class AddAddressToPoints < ActiveRecord::Migration[8.1]
  def change
    add_column :points, :address, :string
  end
end
