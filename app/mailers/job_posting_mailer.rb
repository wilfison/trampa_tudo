# Avisos ao dono da vaga. A regra de cada um (quando ainda vale e quem recebe)
# fica na Notification do evento, a mesma que o push usa.
class JobPostingMailer < ApplicationMailer
  helper JobPostingsHelper

  def new_application(job_application)
    return unless Notification::NewApplication.new(job_application).deliverable_by_email?

    @job_application = job_application
    @job_posting = job_application.job_posting
    @applicant = job_application.user
    mail_owner subject: "Nova candidatura na vaga \"#{@job_posting.title}\""
  end

  def deadline_approaching(job_posting)
    return unless Notification::DeadlineApproaching.new(job_posting).deliverable_by_email?

    @job_posting = job_posting
    mail_owner subject: "Sua vaga \"#{job_posting.title}\" vence em breve"
  end

  def expired(job_posting)
    return unless Notification::Expired.new(job_posting).deliverable_by_email?

    @job_posting = job_posting
    mail_owner subject: "Sua vaga \"#{job_posting.title}\" venceu"
  end

  def closed_by_admin(job_posting)
    return unless Notification::ClosedByAdmin.new(job_posting).deliverable_by_email?

    @job_posting = job_posting
    mail_owner subject: "Sua vaga \"#{job_posting.title}\" foi encerrada pela moderação"
  end

  private
    def mail_owner(subject:)
      @owner = @job_posting.user
      mail subject:, to: @owner.email_address
    end
end
