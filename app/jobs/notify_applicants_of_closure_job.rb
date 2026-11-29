# Um aviso por candidato, enfileirado aqui em lotes: o controller que encerra a
# vaga não carrega as candidaturas.
class NotifyApplicantsOfClosureJob < ApplicationJob
  # A vaga foi apagada antes de o job rodar.
  discard_on ActiveJob::DeserializationError

  def perform(job_posting)
    job_posting.job_applications.visible.find_in_batches do |job_applications|
      Notification::JobPostingClosed.deliver_all_later(job_applications)
    end
  end
end
