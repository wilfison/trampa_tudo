class HomeController < ApplicationController
  # Teto da lista até a paginação com pagy (etapa 4).
  JOB_POSTINGS_LIMIT = 50

  allow_unauthenticated_access

  def index
    @job_postings = JobPosting.visible.open.recent.includes(:user, :locality).limit(JOB_POSTINGS_LIMIT).load
    # Sem o counter_cache: ele conta também as candidaturas de contas suspensas.
    @application_counts = JobApplication.visible.where(job_posting: @job_postings).group(:job_posting_id).count
  end
end
