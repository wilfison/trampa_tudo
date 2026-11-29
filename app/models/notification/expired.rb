# Para o dono da vaga. record: JobPosting.
class Notification::Expired < Notification
  def recipient = job_posting.user

  def push_message
    { title: "Sua vaga venceu", body: "#{job_posting.title} saiu da lista. Toque para renovar o prazo.",
      path: routes.job_posting_path(job_posting), tag: "job-posting-#{job_posting.id}-deadline" }
  end

  def mail = JobPostingMailer.expired(record)

  private
    def job_posting = record

    def due? = job_posting.status == :expired
end
