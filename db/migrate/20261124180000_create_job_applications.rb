class CreateJobApplications < ActiveRecord::Migration[8.1]
  def change
    create_table :job_applications do |t|
      # O índice único abaixo começa por job_posting_id e já serve às buscas por vaga.
      t.references :job_posting, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
    add_index :job_applications, %i[job_posting_id user_id], unique: true

    add_column :job_postings, :job_applications_count, :integer, null: false, default: 0
  end
end
