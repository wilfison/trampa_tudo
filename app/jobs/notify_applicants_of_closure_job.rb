# Um e-mail por candidato, enfileirados em lote: o controller que encerra a
# vaga não carrega as candidaturas.
class NotifyApplicantsOfClosureJob < ApplicationJob
  # A vaga foi apagada antes de o job rodar.
  discard_on ActiveJob::DeserializationError

  def perform(job_posting)
    job_posting.job_applications.visible.find_in_batches do |job_applications|
      ActionMailer.deliver_all_later(*job_applications.map { |job_application| JobApplicationMailer.job_posting_closed(job_application) })
    end
  end
end
