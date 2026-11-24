class CreateLocalities < ActiveRecord::Migration[8.1]
  def change
    create_table :localities do |t|
      t.string :name, null: false
      t.references :municipality, null: false, foreign_key: true, index: false
      t.integer :position, null: false, default: 1

      t.timestamps
    end
    add_index :localities, "municipality_id, lower(name)", unique: true, name: "index_localities_on_municipality_id_and_lower_name"
  end
end
