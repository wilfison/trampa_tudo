class CreateCategories < ActiveRecord::Migration[8.1]
  def up
    create_table :categories do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.integer :position, null: false, default: 1
      t.timestamps
    end
    # Igual à validação do model, que não diferencia maiúsculas.
    add_index :categories, "lower(name)", unique: true, name: "index_categories_on_lower_name"
    add_index :categories, :slug, unique: true

    add_reference :job_postings, :category, foreign_key: true

    # Vagas de antes da categoria vão para "Outros", que o seed também cria.
    execute <<~SQL.squish
      INSERT INTO categories (name, slug, position, created_at, updated_at)
      VALUES ('Outros', 'outros', 99, NOW(), NOW())
      ON CONFLICT (slug) DO NOTHING
    SQL
    execute <<~SQL.squish
      UPDATE job_postings SET category_id = (SELECT id FROM categories WHERE slug = 'outros')
      WHERE category_id IS NULL
    SQL

    change_column_null :job_postings, :category_id, false
  end

  def down
    remove_reference :job_postings, :category, foreign_key: true
    drop_table :categories
  end
end
