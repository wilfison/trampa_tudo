# Para o candidato, quando a vaga é encerrada pelo dono ou vence. A da moderação
# só avisa o dono. record: JobApplication.
class Notification::JobPostingClosed < Notification
  def recipient = record.user

  # Sem carregar o candidato: o deliver_all_later monta centenas de uma vez.
  def recipient_id = record.user_id

  def push_message
    { title: "Vaga encerrada", body: "#{job_posting.title} #{reason} e não recebe mais candidaturas.",
      path: routes.my_job_applications_path, tag: "job-posting-#{job_posting.id}-closed" }
  end

  def reason
    job_posting.closed? ? "foi encerrada pelo dono" : "chegou ao fim do prazo"
  end

  def mail = JobApplicationMailer.job_posting_closed(record)

  private
    def job_posting = record.job_posting

    # Reaberta, encerrada pela moderação ou escondida pela suspensão do dono.
    def due?
      !job_posting.open? && !job_posting.closed_by_admin? && !job_posting.user.suspended?
    end
end
