class Admin::JobPostingsController < Admin::BaseController
  def index
    @filter = JobPosting::AdminFilter.new(filter_params)
    @pagy, @job_postings = pagy(@filter.apply(JobPosting.all).includes(:user, :locality))
  end

  def destroy
    job_posting = JobPosting.find(params[:id])
    job_posting.destroy!
    redirect_back_or_to admin_job_postings_path, notice: "Vaga \"#{job_posting.title}\" removida.", status: :see_other
  end

  private
    def filter_params
      params.permit(:q, :category, :locality_id, :employment_type, :work_mode, :status, :user_id)
    end
end
