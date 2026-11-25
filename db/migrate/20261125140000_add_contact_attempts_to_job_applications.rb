class AddContactAttemptsToJobApplications < ActiveRecord::Migration[8.1]
  def change
    change_table :job_applications, bulk: true do |t|
      t.integer :contact_attempts_count, null: false, default: 0
      t.datetime :last_contact_attempt_at
    end
  end
end
