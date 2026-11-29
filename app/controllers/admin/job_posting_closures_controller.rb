class Admin::JobPostingClosuresController < Admin::BaseController
  before_action :set_job_posting

  def create
    unless @job_posting.closed_by_admin?
      AuditEvent.record("job_posting.close_by_admin", subject: @job_posting) { @job_posting.close!(by_admin: true) }
      JobPostingMailer.closed_by_admin(@job_posting).deliver_later
    end
    redirect_back_to_job_postings notice: "Vaga \"#{@job_posting.title}\" encerrada."
  end

  def destroy
    if @job_posting.closed_by_admin?
      AuditEvent.record("job_posting.reopen_by_admin", subject: @job_posting) { @job_posting.reopen! }
      redirect_back_to_job_postings notice: "Vaga \"#{@job_posting.title}\" reaberta."
    else
      redirect_back_to_job_postings alert: "A vaga não foi encerrada pela moderação."
    end
  end

  private
    def set_job_posting
      @job_posting = JobPosting.find(params[:job_posting_id])
    end

    # Volta à lista filtrada ou à página da vaga, de onde o admin veio.
    def redirect_back_to_job_postings(**flash)
      redirect_back_or_to admin_job_postings_path, status: :see_other, **flash
    end
end
