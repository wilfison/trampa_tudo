# Avisos ao dono da vaga. Cada action confere o estado na hora do envio, e não
# só quando o e-mail entrou na fila: a vaga pode ter sido renovada, reaberta ou
# escondida pela suspensão do dono nesse meio-tempo.
class JobPostingMailer < ApplicationMailer
  def new_application(job_application)
    @job_application = job_application
    @job_posting = job_application.job_posting
    @applicant = job_application.user
    return if @applicant.suspended? || @job_posting.closed_by_admin?

    mail_owner subject: "Nova candidatura na vaga \"#{@job_posting.title}\""
  end

  def deadline_approaching(job_posting)
    @job_posting = job_posting
    return unless job_posting.open? && job_posting.deadline_on <= Date.current + JobPosting::DEADLINE_REMINDER_DAYS

    mail_owner subject: "Sua vaga \"#{job_posting.title}\" vence em breve"
  end

  def expired(job_posting)
    @job_posting = job_posting
    return unless job_posting.status == :expired

    mail_owner subject: "Sua vaga \"#{job_posting.title}\" venceu"
  end

  def closed_by_admin(job_posting)
    @job_posting = job_posting
    return unless job_posting.closed_by_admin?

    mail_owner subject: "Sua vaga \"#{job_posting.title}\" foi encerrada pela moderação"
  end

  private
    def mail_owner(subject:)
      @owner = @job_posting.user
      mail subject:, to: @owner.email_address if @owner.notifiable?
    end
end
