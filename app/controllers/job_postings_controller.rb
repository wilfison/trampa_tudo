# Vagas. Ler e buscar é livre; publicar exige perfil completo; editar, apagar, encerrar e renovar, só o dono.
class JobPostingsController < ApplicationController
  allow_unauthenticated_access only: %i[ index show ]
  require_complete_profile only: %i[ new create ]
  rate_limit to: 5, within: 1.hour, only: :create, by: -> { Current.user.id }, with: :render_rate_limited_job_posting
  before_action :set_own_job_posting, only: %i[ edit update destroy close renew ]
  before_action :refuse_moderated_job_posting, only: %i[ edit update renew ]

  def index
    @filter = JobPosting::Filter.new(filter_params)
    @pagy, @job_postings = pagy(@filter.apply(JobPosting.visible).includes(:user, :locality))
    @job_postings = @job_postings.load
    # Sem o counter_cache: ele conta também as candidaturas de contas suspensas.
    @application_counts = JobApplication.visible.where(job_posting: @job_postings).group(:job_posting_id).count
  end

  def show
    # A ação é pública: authenticated? retoma a sessão, se houver.
    signed_in = authenticated?
    @job_posting = JobPosting.includes(:user, :category, locality: :municipality).find(params[:id])
    raise ActiveRecord::RecordNotFound unless viewable?(@job_posting)
    # Só o id ou o slug de um título antigo: 301 para a URL canônica, a que o Google indexa.
    # no-store: o navegador guarda 301 para sempre, e um título que vai e volta
    # (A → B → A) prenderia o visitante num laço de redirect.
    if params[:id] != @job_posting.to_param
      no_store
      return redirect_to job_posting_path(@job_posting, request.query_parameters), status: :moved_permanently
    end
    return unless signed_in

    @admin = Current.user.admin?
    @owner = @job_posting.user == Current.user
    if @owner
      unless @job_posting.closed_by_admin?
        @job_applications = @job_posting.job_applications.visible.includes(user: :locality).order(:created_at).load
      end
    else
      @job_application = @job_posting.job_applications.find_by(user: Current.user)
      @report = @job_posting.reports.find_by(user: Current.user) unless @admin
    end
  end

  def new
    @job_posting = Current.user.job_postings.new(locality_id: Current.user.locality_id)
  end

  def create
    @job_posting = Current.user.job_postings.new(job_posting_params)

    if @job_posting.save
      flash[:push_invite] = true
      redirect_to @job_posting, notice: "Vaga publicada.", status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @job_posting.update(job_posting_params)
      redirect_to @job_posting, notice: "Vaga atualizada.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    # O botão some quando não pode, mas uma aba antiga ainda manda o DELETE.
    # Com a linha travada, uma candidatura não entra entre a checagem e a exclusão.
    if @job_posting.with_lock { @job_posting.deletable_by_owner? && @job_posting.destroy! }
      redirect_to root_path, notice: "Vaga excluída.", status: :see_other
    else
      redirect_to @job_posting, status: :see_other, alert: undeletable_message
    end
  end

  def close
    # Com a linha travada: dois cliques em "Encerrar" (duas abas) não avisam os candidatos duas vezes.
    notify_applicants = @job_posting.with_lock do
      next false if @job_posting.closed?

      due = @job_posting.closure_notice_due?
      @job_posting.close!
      @job_posting.closure_notified! if due
      due
    end
    NotifyApplicantsOfClosureJob.perform_later(@job_posting) if notify_applicants
    redirect_to @job_posting, notice: "Vaga encerrada.", status: :see_other
  end

  def renew
    # O botão só aparece se renovável, mas uma aba antiga ainda manda o PATCH.
    unless @job_posting.renewable?
      return redirect_to @job_posting, status: :see_other,
                                       alert: "A vaga já tem prazo até #{l(@job_posting.deadline_on, format: :long)}."
    end

    @job_posting.renew!
    redirect_to @job_posting, notice: "Prazo renovado até #{l(@job_posting.deadline_on, format: :long)}.",
                              status: :see_other
  end

  private
    # Busca só entre as vagas do usuário logado: vaga de outro dá 404.
    def set_own_job_posting
      @job_posting = Current.user.job_postings.find(params[:id])
    end

    # Vaga de conta suspensa ou encerrada pela moderação: só o admin vê, e o
    # dono vê a sua (a conta suspensa nem loga).
    def viewable?(job_posting)
      (!job_posting.user.suspended? && !job_posting.closed_by_admin?) ||
        job_posting.user == Current.user || Current.user&.admin?
    end

    # O dono não reabre nem reescreve a vaga que a moderação encerrou.
    def refuse_moderated_job_posting
      return unless @job_posting.closed_by_admin?

      redirect_to @job_posting, status: :see_other,
                                alert: "A vaga foi encerrada pela moderação e não pode ser reaberta nem editada."
    end

    def undeletable_message
      if @job_posting.closed_by_admin?
        "A vaga foi encerrada pela moderação e não pode ser excluída."
      elsif @job_posting.open?
        "A vaga já recebeu candidaturas e não pode ser excluída. Para tirá-la da lista, encerre a vaga."
      else
        "A vaga já recebeu candidaturas e não pode ser excluída."
      end
    end

    # Volta ao formulário com o que foi digitado, para não perder o texto.
    def render_rate_limited_job_posting
      @job_posting = Current.user.job_postings.new(job_posting_params)
      flash.now[:alert] = "Você publicou muitas vagas em pouco tempo. Tente de novo mais tarde."
      render :new, status: :too_many_requests
    end

    def filter_params
      params.permit(:q, :category, :locality_id, :employment_type, :work_mode, :status)
    end

    def job_posting_params
      params.expect(job_posting: %i[ title description category_id locality_id employment_type work_mode salary
                                     deadline_on ])
    end
end
