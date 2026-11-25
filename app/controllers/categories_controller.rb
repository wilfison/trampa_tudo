# Página de uma categoria: as vagas abertas dela, como uma seção do fórum.
class CategoriesController < ApplicationController
  allow_unauthenticated_access

  def show
    @category = Category.find_by!(slug: params[:id])
    listed = @category.job_postings.visible.open
    @total = listed.count
    @job_postings = listed.recent.includes(:user, :locality).limit(HomeController::JOB_POSTINGS_LIMIT).load
    # Sem o counter_cache: ele conta também as candidaturas de contas suspensas.
    @application_counts = JobApplication.visible.where(job_posting: @job_postings).group(:job_posting_id).count
  end
end
