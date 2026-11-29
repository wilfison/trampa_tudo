# Preview all emails at http://localhost:3000/rails/mailers/job_application_mailer
# Vaga e usuários só em memória, sem ler nem gravar no banco de dev.
class JobApplicationMailerPreview < ActionMailer::Preview
  # Preview this email at http://localhost:3000/rails/mailers/job_application_mailer/job_posting_closed
  def job_posting_closed
    job_posting = JobPosting.new(id: 123, title: "Ajudante de pedreiro", user: User.new(name: "Maria Souza"),
                                 deadline_on: Date.current + 20, closed_at: Time.current)
    applicant = User.new(name: "João Lima", email_address: "joao@example.com", email_verified_at: Time.current)
    JobApplicationMailer.job_posting_closed(JobApplication.new(job_posting:, user: applicant))
  end
end
