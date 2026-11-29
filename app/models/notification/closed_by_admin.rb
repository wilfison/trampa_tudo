# Para o dono da vaga. record: JobPosting.
class Notification::ClosedByAdmin < Notification
  def recipient = job_posting.user

  def push_message
    { title: "Sua vaga foi encerrada", body: "A moderação encerrou #{job_posting.title}#{reason_suffix}.",
      path: routes.job_posting_path(job_posting), tag: "job-posting-#{job_posting.id}-closed" }
  end

  def mail = JobPostingMailer.closed_by_admin(record)

  private
    def job_posting = record

    def reason_suffix
      return unless job_posting.moderation_reason

      ": #{JobPosting.human_attribute_name("moderation_reason.#{job_posting.moderation_reason}")}"
    end

    # A moderação pode ter reaberto antes do envio.
    def due? = job_posting.closed_by_admin?
end
