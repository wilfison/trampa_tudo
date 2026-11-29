class JobApplicationMailer < ApplicationMailer
  # Encerrada pelo dono ou vencida. A da moderação não avisa os candidatos.
  def job_posting_closed(job_application)
    @job_application = job_application
    @job_posting = job_application.job_posting
    @applicant = job_application.user
    return if @job_posting.open? || @job_posting.closed_by_admin?
    return unless @applicant.notifiable? && !@job_posting.user.suspended?

    mail subject: "A vaga \"#{@job_posting.title}\" foi encerrada", to: @applicant.email_address
  end
end
