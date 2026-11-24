# Candidatar-se e retirar a candidatura, sempre do usuário logado.
class JobApplicationsController < ApplicationController
  before_action :set_job_posting

  def create
    job_application = @job_posting.job_applications.new(user: Current.user)

    if job_application.save
      redirect_to @job_posting, notice: "Candidatura enviada.", status: :see_other
    else
      redirect_to @job_posting, alert: job_application.errors.full_messages.to_sentence, status: :see_other
    end
  rescue ActiveRecord::RecordNotUnique
    # Clique duplo: os dois pedidos passam na validação e o índice único barra o segundo.
    redirect_to @job_posting, notice: "Candidatura enviada.", status: :see_other
  end

  def destroy
    # Sem find_by!: retirar de novo (duas abas, clique duplo) não é erro.
    @job_posting.job_applications.find_by(user: Current.user)&.destroy!
    redirect_to @job_posting, notice: "Candidatura retirada.", status: :see_other
  end

  private
    # Sem login, volta para a página da vaga depois de entrar. O padrão guarda
    # request.url, que aqui é um POST/DELETE sem rota GET.
    def request_authentication
      session[:return_to_after_authenticating] = job_posting_url(params[:job_posting_id])
      redirect_to new_session_path
    end

    def set_job_posting
      @job_posting = JobPosting.find(params[:job_posting_id])
    end
end
