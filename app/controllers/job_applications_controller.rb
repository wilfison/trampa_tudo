# Candidatar-se e retirar a candidatura, sempre do usuário logado.
class JobApplicationsController < ApplicationController
  # Antes do gate: vaga inexistente dá 404 em vez de virar a página de retorno.
  before_action :set_job_posting
  require_complete_profile only: :create
  rate_limit to: 20, within: 1.hour, only: :create, by: -> { Current.user.id },
             with: -> { redirect_to @job_posting, alert: "Muitas candidaturas em pouco tempo. Tente de novo mais tarde.",
                                                  status: :see_other }

  def create
    job_application = @job_posting.job_applications.new(user: Current.user)

    if job_application.save
      Notification::NewApplication.deliver_later(job_application)
      flash[:push_invite] = true
      redirect_to @job_posting, notice: "Candidatura enviada.", status: :see_other
    else
      redirect_to @job_posting, alert: job_application.errors.full_messages.to_sentence, status: :see_other
    end
  rescue ActiveRecord::RecordNotUnique
    # Clique duplo: os dois pedidos passam na validação e o índice único barra o segundo.
    redirect_to @job_posting, notice: "Candidatura enviada.", status: :see_other
  rescue ActiveRecord::InvalidForeignKey
    # O dono apagou a vaga entre o carregamento e o INSERT.
    redirect_to root_path, alert: "Esta vaga não existe mais.", status: :see_other
  end

  def destroy
    # Sem find_by!: retirar de novo (duas abas, clique duplo) não é erro.
    @job_posting.job_applications.find_by(user: Current.user)&.destroy!
    redirect_to (@job_posting.user.suspended? ? root_path : @job_posting), notice: "Candidatura retirada.",
                                                                        status: :see_other
  end

  private
    # Depois de entrar ou de completar o perfil, volta para a página da vaga: o
    # padrão guarda request.url, que aqui é um POST/DELETE sem rota GET.
    def request_authentication
      session[:return_to_after_authenticating] = job_posting_return_url
      redirect_to new_session_path
    end

    def return_url_after_completing_profile
      job_posting_return_url
    end

    # O login roda antes do set_job_posting. A vaga carregada dá a URL canônica,
    # sem o 301 de um slug velho.
    def job_posting_return_url
      job_posting_url(@job_posting || JobPosting.find_by(id: params[:job_posting_id]) || params[:job_posting_id])
    end

    # Retirar vale mesmo com a vaga escondida pela suspensão do autor, que pode voltar.
    def set_job_posting
      scope = action_name == "create" ? JobPosting.visible : JobPosting
      @job_posting = scope.find(params[:job_posting_id])
    end
end
