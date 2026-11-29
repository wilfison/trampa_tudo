# Prazo para o qual o dono já recebeu o aviso de vencimento. Separado do
# closure_notified_for (aviso aos candidatos): encerrar e renovar no mesmo dia
# mantém o prazo, e o dono ainda precisa saber quando ele vencer.
class AddExpirationNotifiedForToJobPostings < ActiveRecord::Migration[8.1]
  def change
    add_column :job_postings, :expiration_notified_for, :date

    # Até aqui o job marcava o vencimento só no closure_notified_for: sem copiar, o
    # dono da vaga vencida que já foi avisado receberia o aviso de novo.
    up_only do
      execute <<~SQL.squish
        UPDATE job_postings SET expiration_notified_for = closure_notified_for
        WHERE closed_at IS NULL AND closure_notified_for = deadline_on AND deadline_on < CURRENT_DATE
      SQL
    end
  end
end
