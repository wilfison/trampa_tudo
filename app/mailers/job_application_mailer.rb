class JobApplicationMailer < ApplicationMailer
  def job_posting_closed(job_application)
    notification = Notification::JobPostingClosed.new(job_application)
    return unless notification.deliverable_by_email?

    @job_application = job_application
    @job_posting = job_application.job_posting
    @applicant = job_application.user
    @reason = notification.reason
    mail subject: "A vaga \"#{@job_posting.title}\" foi encerrada", to: @applicant.email_address
  end
end
