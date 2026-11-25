# Todas as vagas do usuário, inclusive encerradas e vencidas, que saem da home.
class MyJobPostingsController < ApplicationController
  def index
    @pagy, @job_postings = pagy(Current.user.job_postings.recent.includes(:locality))
    @job_postings = @job_postings.load
    # Sem o counter_cache: ele conta também as candidaturas de contas suspensas.
    @application_counts = JobApplication.visible.where(job_posting: @job_postings).group(:job_posting_id).count
  end
end
