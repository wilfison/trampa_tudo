class Admin::JobPostingsController < Admin::BaseController
  def index
    @job_postings = JobPosting.recent.includes(:user, :locality).limit(LIST_LIMIT)
  end

  def destroy
    job_posting = JobPosting.find(params[:id])
    job_posting.destroy!
    redirect_to admin_job_postings_path, notice: "Vaga \"#{job_posting.title}\" removida.", status: :see_other
  end
end
