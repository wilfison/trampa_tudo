class AddClosedByAdminToJobPostings < ActiveRecord::Migration[8.1]
  def change
    add_column :job_postings, :closed_by_admin, :boolean, default: false, null: false
  end
end
