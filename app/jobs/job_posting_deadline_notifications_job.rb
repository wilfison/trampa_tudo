# Roda uma vez por dia (config/recurring.yml): lembra o dono do prazo acabando
# e avisa o vencimento ao dono e aos candidatos. Marca a vaga antes de enfileirar:
# rodar duas vezes no mesmo dia não manda o aviso de novo.
class JobPostingDeadlineNotificationsJob < ApplicationJob
  def perform
    JobPosting.visible.awaiting_deadline_reminder.find_each do |job_posting|
      job_posting.update_columns(deadline_reminded_for: job_posting.deadline_on)
      JobPostingMailer.deadline_approaching(job_posting).deliver_later
    end

    JobPosting.visible.awaiting_expiration_notice.find_each do |job_posting|
      job_posting.closure_notified!
      JobPostingMailer.expired(job_posting).deliver_later
      NotifyApplicantsOfClosureJob.perform_later(job_posting)
    end
  end
end
