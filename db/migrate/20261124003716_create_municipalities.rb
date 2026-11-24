class CreateMunicipalities < ActiveRecord::Migration[8.1]
  def change
    create_table :municipalities do |t|
      t.string :name, null: false
      t.string :state, null: false, limit: 2

      t.timestamps
    end
    add_index :municipalities, "lower(name), state", unique: true, name: "index_municipalities_on_lower_name_and_state"
  end
end
