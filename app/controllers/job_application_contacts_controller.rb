# Contato do dono da vaga com um candidato: registra a tentativa e abre o
# discador ou o WhatsApp. O número não aparece na tela, mas o destino do
# redirect o revela no momento do clique.
class JobApplicationContactsController < ApplicationController
  before_action :set_job_application, :refuse_moderated_job_posting, :set_channel, :require_contactable_applicant
  # Depois das checagens: pedido recusado não gasta o limite.
  rate_limit to: 30, within: 1.hour, by: -> { Current.user.id },
             with: -> { redirect_to @job_application.job_posting, status: :see_other,
                                                                  alert: "Muitos contatos em pouco tempo. Tente de novo mais tarde." }

  def create
    @job_application.register_contact_attempt!
    # URI.parse: o Brakeman acusa redirect para valor vindo de model; o destino
    # sai do celular validado (E.164) e de um canal da lista, e URL malformada levanta erro.
    redirect_to URI.parse(@job_application.contact_url(@channel)).to_s, allow_other_host: true, status: :see_other
  end

  private
    # O padrão guarda request.url, que aqui é um POST sem rota GET: depois do
    # login, o GET daria 404. Volta para a vaga da candidatura.
    def request_authentication
      job_posting = JobPosting.joins(:job_applications).find_by(job_applications: { id: params[:id] })
      session[:return_to_after_authenticating] = job_posting ? job_posting_url(job_posting) : my_job_postings_url
      redirect_to new_session_path
    end

    # Só candidaturas visíveis das vagas do usuário logado: as dos outros dão 404.
    def set_job_application
      @job_application = JobApplication.visible.includes(:user, :job_posting)
                                       .where(job_posting: Current.user.job_postings).find(params[:id])
    end

    def set_channel
      @channel = params[:channel]
      raise ActionController::BadRequest, "canal de contato inválido" unless @channel.in?(JobApplication::CONTACT_CHANNELS)
    end

    def refuse_moderated_job_posting
      return unless @job_application.job_posting.closed_by_admin?

      redirect_to @job_application.job_posting, status: :see_other,
                                                alert: "A vaga foi encerrada pela moderação: o contato com os candidatos não está disponível."
    end

    def require_contactable_applicant
      return if @job_application.contactable?

      redirect_to @job_application.job_posting, alert: "Este candidato não tem celular cadastrado.", status: :see_other
    end
end
