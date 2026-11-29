# Para o dono da vaga. record: JobPosting.
class Notification::DeadlineApproaching < Notification
  def recipient = job_posting.user

  def push_message
    { title: "Sua vaga vence em breve", body: "#{job_posting.title} fica aberta até #{deadline}. Toque para renovar.",
      path: routes.job_posting_path(job_posting), tag: "job-posting-#{job_posting.id}-deadline" }
  end

  def mail = JobPostingMailer.deadline_approaching(record)

  private
    def job_posting = record

    # Renovada depois de entrar na fila: o prazo já não está perto.
    def due?
      job_posting.open? && job_posting.deadline_on <= Date.current + JobPosting::DEADLINE_REMINDER_DAYS
    end
end
