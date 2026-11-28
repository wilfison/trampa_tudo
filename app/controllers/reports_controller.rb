# Denúncia de vaga: exige login e e-mail confirmado (o celular, não).
class ReportsController < ApplicationController
  # Antes dos outros gates (o login roda antes de tudo): vaga escondida dá 404.
  before_action :set_job_posting
  before_action :require_verified_email
  before_action :refuse_own_or_repeated_report
  rate_limit to: 10, within: 1.hour, only: :create, by: -> { Current.user.id },
             with: -> { redirect_to @job_posting, alert: "Muitas denúncias em pouco tempo. Tente de novo mais tarde.",
                                                  status: :see_other }

  def new
    @report = @job_posting.reports.new
  end

  def create
    @report = @job_posting.reports.new(report_params.merge(user: Current.user))

    if @report.save
      redirect_to @job_posting, notice: "Denúncia enviada. A moderação vai analisar.", status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    # Clique duplo: os dois pedidos passam na validação e o índice único barra o segundo.
    redirect_to @job_posting, notice: "Denúncia enviada. A moderação vai analisar.", status: :see_other
  rescue ActiveRecord::InvalidForeignKey
    # O dono apagou a vaga entre o carregamento e o INSERT.
    redirect_to root_path, alert: "Esta vaga não existe mais.", status: :see_other
  end

  private
    def set_job_posting
      @job_posting = JobPosting.visible.find(params[:job_posting_id])
    end

    # O POST sem login (sessão vencida no meio do form) não tem GET para voltar:
    # volta à vaga. O login roda antes do set_job_posting.
    def request_authentication
      session[:return_to_after_authenticating] =
        (request.get? || request.head?) ? request.url : job_posting_url(JobPosting.find_by(id: params[:job_posting_id]) || params[:job_posting_id])
      redirect_to new_session_path
    end

    def require_verified_email
      return if Current.user.email_verified?

      # Mesma volta do gate de perfil completo: depois de confirmar, retoma a denúncia.
      session[:return_to_after_completing_profile] =
        (request.get? || request.head?) ? request.url : job_posting_url(@job_posting)
      redirect_to email_verification_path, alert: "Confirme seu e-mail para denunciar.", status: :see_other
    end

    # O admin modera pela fila, sem denunciar.
    def refuse_own_or_repeated_report
      if Current.user.admin?
        redirect_to @job_posting, alert: "Admin modera pela fila de denúncias.", status: :see_other
      elsif @job_posting.user == Current.user
        redirect_to @job_posting, alert: "Você não pode denunciar a própria vaga.", status: :see_other
      elsif @job_posting.reports.exists?(user: Current.user)
        redirect_to @job_posting, notice: "Você já denunciou esta vaga.", status: :see_other
      end
    end

    def report_params
      params.expect(report: %i[ reason details ])
    end
end
