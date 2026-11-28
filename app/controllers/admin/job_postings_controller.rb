class Admin::JobPostingsController < Admin::BaseController
  def index
    @filter = JobPosting::AdminFilter.new(filter_params)
    @pagy, @job_postings = pagy(@filter.apply(JobPosting.all).includes(:user, :locality))
  end

  def show
    @job_posting = JobPosting.includes(:user, :locality, :category).find(params[:id])
    @job_applications = @job_posting.job_applications.includes(user: :locality).order(:created_at, :id)
    reports = @job_posting.reports.includes(:user).order(created_at: :desc, id: :desc)
    pending, @reviewed_reports = reports.partition(&:pending?)
    # Como Report.queued: a de conta suspensa fica fora da fila (reativar a devolve), mas o admin ainda a vê.
    @suspended_reports, @pending_reports = pending.partition { |report| report.user.suspended? }
    @author_job_postings_count = @job_posting.user.job_postings.count
    @audit_events = AuditEvent.about(@job_posting).recent.includes(:actor).load
  end

  # Da tela da vaga, voltar para ela daria 404: vai para a lista.
  def destroy
    job_posting = JobPosting.find(params[:id])
    AuditEvent.record("job_posting.remove", subject: job_posting, author_id: job_posting.user_id,
                                             reports: job_posting.reports.count) { job_posting.destroy! }
    notice = "Vaga \"#{job_posting.title}\" removida."

    if params[:from] == "show"
      redirect_to admin_job_postings_path, notice:, status: :see_other
    else
      redirect_back_or_to admin_job_postings_path, notice:, status: :see_other
    end
  end

  private
    def filter_params
      params.permit(:q, :category, :locality_id, :employment_type, :work_mode, :status, :user_id)
    end
end
