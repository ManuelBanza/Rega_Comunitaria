class AddInterventionTypeToPoints < ActiveRecord::Migration[8.1]
  def change
    add_column :points, :intervention_type, :string, null: false, default: "operational"
    add_index :points, :intervention_type
    add_check_constraint :points, "intervention_type IN ('operational', 'planning')"
  end
end
