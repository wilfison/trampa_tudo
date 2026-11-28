# Volta do Google. O POST que inicia o login é atendido pelo middleware do OmniAuth;
# só chega aqui (passthru) quando o login com Google está desligado.
class OmniauthCallbacksController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_session_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }

  def passthru
    head :not_found
  end

  def create
    google = GoogleAccount.from_auth(request.env["omniauth.auth"])
    return failure unless google

    if identity = google.identity
      sign_in_with_google identity.user
    else
      redirect_to new_session_path, alert: "Não há conta vinculada a esta conta do Google."
    end
  end

  def failure
    redirect_to new_session_path, alert: "Não foi possível entrar com o Google. Tente de novo ou use e-mail e senha."
  end

  private
    def sign_in_with_google(user)
      if user.suspended?
        redirect_to new_session_path, alert: "Esta conta está suspensa."
      else
        start_new_session_for user
        redirect_to after_authentication_url, notice: "Olá, #{user.name}!"
      end
    end
end
