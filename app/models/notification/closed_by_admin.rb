# Para o dono da vaga. record: JobPosting.
class Notification::ClosedByAdmin < Notification
  def recipient = job_posting.user

  def push_message
    { title: "Sua vaga foi encerrada", body: "A moderação encerrou #{job_posting.title}.",
      path: routes.job_posting_path(job_posting), tag: "job-posting-#{job_posting.id}-closed" }
  end

  def mail = JobPostingMailer.closed_by_admin(record)

  private
    def job_posting = record

    # A moderação pode ter reaberto antes do envio.
    def due? = job_posting.closed_by_admin?
end
