class HomeController < ApplicationController
  # Teto da lista até a paginação com pagy (etapa 4).
  JOB_POSTINGS_LIMIT = 50

  allow_unauthenticated_access

  def index
    @job_postings = JobPosting.recent.includes(:user, :locality).limit(JOB_POSTINGS_LIMIT)
  end
end
