class CreateJobPostings < ActiveRecord::Migration[8.1]
  def change
    create_table :job_postings do |t|
      t.string :title, null: false
      t.text :description, null: false
      t.references :user, null: false, foreign_key: true
      t.references :locality, null: false, foreign_key: true
      t.string :employment_type, null: false
      t.string :work_mode, null: false, default: "presencial"
      t.string :salary

      t.timestamps
    end
    add_index :job_postings, :created_at
  end
end
