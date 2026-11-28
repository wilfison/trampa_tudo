# Resolver (a denúncia procede) ou descartar, de uma vez, as denúncias pendentes de uma vaga.
class Admin::ReportReviewsController < Admin::BaseController
  NOTICES = { "resolved" => "resolvidas", "dismissed" => "descartadas" }.freeze
  AUDIT_ACTIONS = { "resolved" => "reports.resolve", "dismissed" => "reports.dismiss" }.freeze

  def create
    job_posting = JobPosting.find(params[:job_posting_id])
    outcome = params[:outcome]

    until_id = params[:until_id].to_i

    if NOTICES.key?(outcome) && until_id.positive?
      AuditEvent.transaction do
        count = Report.review!(job_posting, outcome, until_id:)
        AuditEvent.record(AUDIT_ACTIONS.fetch(outcome), subject: job_posting, count:) if count.positive?
      end
      redirect_back_or_to admin_reports_path, status: :see_other,
                                              notice: "Denúncias da vaga \"#{job_posting.title}\" #{NOTICES[outcome]}."
    else
      redirect_back_or_to admin_reports_path, status: :see_other, alert: "Escolha resolver ou descartar."
    end
  end
end
