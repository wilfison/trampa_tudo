# Motivo (um dos da denúncia) e observação do encerramento pela moderação, que o
# dono vê. As vagas encerradas antes disso ficam sem motivo.
class AddModerationReasonToJobPostings < ActiveRecord::Migration[8.1]
  def change
    add_column :job_postings, :moderation_reason, :string
    add_column :job_postings, :moderation_note, :text
  end
end
