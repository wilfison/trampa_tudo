# Roda uma vez por dia (config/recurring.yml): lembra o dono do prazo acabando
# e avisa o vencimento ao dono e aos candidatos. Marca a vaga antes de enfileirar:
# rodar duas vezes no mesmo dia não manda o aviso de novo.
class JobPostingDeadlineNotificationsJob < ApplicationJob
  def perform
    JobPosting.visible.awaiting_deadline_reminder.find_each do |job_posting|
      job_posting.update_columns(deadline_reminded_for: job_posting.deadline_on)
      Notification::DeadlineApproaching.deliver_later(job_posting)
    end

    JobPosting.visible.awaiting_expiration_notice.find_each do |job_posting|
      # Encerrada e renovada no mesmo dia, a vaga mantém o prazo: os candidatos já
      # ouviram do encerramento dele, e só o dono recebe o aviso de vencimento.
      notify_applicants = job_posting.closure_notified_for != job_posting.deadline_on
      job_posting.update_columns(expiration_notified_for: job_posting.deadline_on,
                                 closure_notified_for: job_posting.deadline_on)
      Notification::Expired.deliver_later(job_posting)
      NotifyApplicantsOfClosureJob.perform_later(job_posting) if notify_applicants
    end
  end
end
