class AddDeadlineAndClosedAtToJobPostings < ActiveRecord::Migration[8.1]
  def up
    change_table :job_postings, bulk: true do |t|
      t.date :deadline_on
      t.datetime :closed_at
    end

    # Vagas antigas: prazo de 30 dias contado da criação, no fuso do app.
    execute <<~SQL.squish
      UPDATE job_postings
      SET deadline_on = (created_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/Sao_Paulo')::date + 30
    SQL

    change_column_null :job_postings, :deadline_on, false
    add_index :job_postings, :deadline_on, where: "closed_at IS NULL", name: "index_job_postings_on_deadline_on_open"
  end

  def down
    remove_index :job_postings, name: "index_job_postings_on_deadline_on_open"
    remove_columns :job_postings, :deadline_on, :closed_at
  end
end
