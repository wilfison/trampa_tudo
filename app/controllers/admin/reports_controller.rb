# Fila de denúncias. Pendentes: uma linha por vaga, as mais denunciadas primeiro.
# Revisadas: uma linha por denúncia, as revisadas há menos tempo primeiro.
class Admin::ReportsController < Admin::BaseController
  def index
    @tab = params[:tab] == "revisadas" ? "revisadas" : "pendentes"
    @tab == "revisadas" ? load_reviewed : load_pending
  end

  private
    def load_pending
      job_postings = JobPosting.joins(:reports).merge(Report.queued).group(:id)
                               .select("job_postings.*, COUNT(reports.id) AS pending_reports_count, " \
                                       "MIN(reports.created_at) AS first_reported_at")
                               .order("pending_reports_count DESC, first_reported_at, job_postings.id")
                               .includes(:user, :locality)
      # O count de uma relação agrupada vira um Hash: o total vem à parte.
      @pagy, @job_postings = pagy(job_postings, count: Report.queued.distinct.count(:job_posting_id))
      @job_postings = @job_postings.load
      @reports_by_job_posting = Report.queued.where(job_posting_id: @job_postings.map(&:id))
                                      .includes(:user).order(:created_at, :id).group_by(&:job_posting_id)
    end

    def load_reviewed
      @pagy, @reports = pagy(Report.reviewed.includes(:user, :job_posting).order(reviewed_at: :desc, id: :desc))
    end
end
