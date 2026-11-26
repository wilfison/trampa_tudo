class CreateReports < ActiveRecord::Migration[8.1]
  def change
    create_table :reports do |t|
      t.references :job_posting, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.string :reason, null: false
      t.text :details
      t.string :status, null: false, default: "pending"
      t.datetime :reviewed_at
      t.timestamps
    end
    add_index :reports, %i[ job_posting_id user_id ], unique: true
    add_index :reports, %i[ status job_posting_id ]
  end
end
