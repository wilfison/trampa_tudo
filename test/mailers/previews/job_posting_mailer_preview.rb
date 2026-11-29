# Preview all emails at http://localhost:3000/rails/mailers/job_posting_mailer
# Vaga e usuários só em memória, sem ler nem gravar no banco de dev.
class JobPostingMailerPreview < ActionMailer::Preview
  # Preview this email at http://localhost:3000/rails/mailers/job_posting_mailer/new_application
  def new_application
    applicant = User.new(name: "João Lima", locality: Locality.new(name: "Pacoval"))
    JobPostingMailer.new_application(JobApplication.new(job_posting: preview_job_posting, user: applicant))
  end

  # Preview this email at http://localhost:3000/rails/mailers/job_posting_mailer/deadline_approaching
  def deadline_approaching
    JobPostingMailer.deadline_approaching(preview_job_posting(deadline_on: Date.current + JobPosting::DEADLINE_REMINDER_DAYS))
  end

  # Preview this email at http://localhost:3000/rails/mailers/job_posting_mailer/expired
  def expired
    JobPostingMailer.expired(preview_job_posting(deadline_on: Date.yesterday))
  end

  # Preview this email at http://localhost:3000/rails/mailers/job_posting_mailer/closed_by_admin
  def closed_by_admin
    JobPostingMailer.closed_by_admin(preview_job_posting(closed_at: Time.current, closed_by_admin: true))
  end

  private
    def preview_job_posting(**attributes)
      JobPosting.new(id: 123, title: "Ajudante de pedreiro", user: User.new(name: "Maria Souza", email_address: "maria@example.com", email_verified_at: Time.current),
                     deadline_on: Date.current + 20, **attributes)
    end
end
