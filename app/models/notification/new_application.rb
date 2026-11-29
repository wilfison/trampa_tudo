# Para o dono da vaga. record: JobApplication.
class Notification::NewApplication < Notification
  def recipient = job_posting.user

  def push_message
    # Uma por vaga: a candidatura nova substitui a anterior na bandeja.
    { title: "Nova candidatura", body: "#{record.user.name} se candidatou a #{job_posting.title}",
      path: routes.job_posting_path(job_posting), tag: "job-posting-#{job_posting.id}-application" }
  end

  def mail = JobPostingMailer.new_application(record)

  private
    def job_posting = record.job_posting

    def due?
      !record.user.suspended? && !job_posting.closed_by_admin?
    end
end
