class AddSearchToJobPostings < ActiveRecord::Migration[8.1]
  # Cópia de JobPosting::SEARCH_VECTOR_SQL (com as colunas): a migration não depende do model.
  SEARCH_VECTOR_SQL = "setweight(to_tsvector('portuguese', unaccent(coalesce(title, ''))), 'A') || " \
                      "setweight(to_tsvector('portuguese', unaccent(coalesce(description, ''))), 'B')".freeze

  def up
    enable_extension "unaccent"
    add_column :job_postings, :search_vector, :tsvector
    add_index :job_postings, :search_vector, using: :gin
    add_index :job_postings, :employment_type
    add_index :job_postings, :work_mode

    execute "UPDATE job_postings SET search_vector = #{SEARCH_VECTOR_SQL}"
  end

  def down
    remove_index :job_postings, :work_mode
    remove_index :job_postings, :employment_type
    remove_column :job_postings, :search_vector
    disable_extension "unaccent"
  end
end
