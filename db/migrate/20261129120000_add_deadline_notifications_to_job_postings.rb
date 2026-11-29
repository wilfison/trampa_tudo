# Guardam o prazo (deadline_on) para o qual o aviso saiu, e não um boolean:
# renovar muda o prazo e libera os avisos do prazo novo sem apagar nada.
class AddDeadlineNotificationsToJobPostings < ActiveRecord::Migration[8.1]
  def change
    add_column :job_postings, :deadline_reminded_for, :date
    # Fim da vaga (vencida ou encerrada pelo dono) já avisado aos candidatos.
    add_column :job_postings, :closure_notified_for, :date
  end
end
