class Admin::JobPostingClosuresController < Admin::BaseController
  before_action :set_job_posting

  # Com until_id (a denúncia pendente mais nova que o admin viu), resolve as
  # denúncias da vaga junto: a moderação encerrou pelo que foi denunciado.
  def create
    reason = params[:reason]
    note = params[:note] if params[:note].is_a?(String)
    return redirect_back_to_job_postings alert: "Escolha o motivo do encerramento." unless reason.in?(Report::REASONS)

    # Com a linha travada: dois admins encerrando juntos não gravam dois eventos nem avisam o dono duas vezes.
    closed_now = @job_posting.with_lock do
      next false if @job_posting.closed_by_admin?

      AuditEvent.record("job_posting.close_by_admin", subject: @job_posting,
                                                      reason: Report.human_attribute_name("reason.#{reason}")) do
        @job_posting.close_by_admin!(reason:, note:)
      end
      resolve_pending_reports
      true
    end
    return redirect_back_to_job_postings alert: "A vaga já foi encerrada pela moderação." unless closed_now

    Notification::ClosedByAdmin.deliver_later(@job_posting)
    redirect_back_to_job_postings notice: "Vaga \"#{@job_posting.title}\" encerrada."
  rescue ActiveRecord::RecordInvalid => error
    redirect_back_to_job_postings alert: error.record.errors.full_messages.to_sentence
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
    def resolve_pending_reports
      until_id = params[:until_id].to_i
      return unless until_id.positive?

      count = Report.review!(@job_posting, "resolved", until_id:)
      AuditEvent.record("reports.resolve", subject: @job_posting, count:) if count.positive?
    end

    def set_job_posting
      @job_posting = JobPosting.find(params[:job_posting_id])
    end

    # Volta à lista filtrada ou à página da vaga, de onde o admin veio.
    def redirect_back_to_job_postings(**flash)
      redirect_back_or_to admin_job_postings_path, status: :see_other, **flash
    end
end
