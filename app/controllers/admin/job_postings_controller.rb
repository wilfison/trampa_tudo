class Admin::JobPostingsController < Admin::BaseController
  def index
    @pagy, @job_postings = pagy(JobPosting.recent.includes(:user, :locality))
  end

  def destroy
    job_posting = JobPosting.find(params[:id])
    job_posting.destroy!
    redirect_back_or_to admin_job_postings_path, notice: "Vaga \"#{job_posting.title}\" removida.", status: :see_other
  end
end
