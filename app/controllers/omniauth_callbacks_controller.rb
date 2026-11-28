# Volta do Google. O POST que inicia o login é atendido pelo middleware do OmniAuth;
# só chega aqui (passthru) quando o login com Google está desligado.
class OmniauthCallbacksController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
    redirect_to authenticated? ? edit_profile_path : new_session_path,
                alert: "Muitas tentativas. Tente de novo daqui a pouco."
  }

  def passthru
    head :not_found
  end

  def create
    google = GoogleAccount.from_auth(request.env["omniauth.auth"])
    return failure unless google
    return link_to_signed_in_user(google) if authenticated?

    if identity = google.identity
      sign_in_with_google identity.user
    elsif user = google.user_with_same_email
      link_after_password_sign_in user, google
    else
      store_pending_google_account google
      redirect_to new_google_registration_path
    end
  end

  def failure
    if authenticated?
      redirect_to edit_profile_path, alert: "Não foi possível falar com o Google. Tente de novo."
    else
      redirect_to new_session_path, alert: "Não foi possível entrar com o Google. Tente de novo ou use e-mail e senha."
    end
  end

  private
    # Logado, a volta do Google é o vínculo pedido no perfil: nunca troca a conta logada.
    def link_to_signed_in_user(google)
      if identity = google.identity
        message = identity.user == Current.user ? "Esta conta do Google já está vinculada." :
                                                  "Esta conta do Google já está vinculada a outra conta."
        redirect_to edit_profile_path, alert: message
      elsif Current.user.google_identity
        redirect_to edit_profile_path, alert: "Sua conta já está vinculada a outra conta do Google."
      elsif google.user_with_same_email.then { it && it != Current.user }
        # O dono da outra conta entraria pelo Google na conta de quem vinculou.
        redirect_to edit_profile_path, alert: "Esta conta do Google usa o e-mail de outra conta do Trampa Tudo."
      else
        store_pending_google_account google
        redirect_to new_google_identity_path
      end
    end

    # Nunca vincula sozinho: quem tem o e-mail no Google pode não ser o dono da conta.
    def link_after_password_sign_in(user, google)
      if user.google_identity
        redirect_to new_session_path(email_address: google.email),
                    alert: "Esta conta já está vinculada a outra conta do Google. Entre com ela ou com a sua senha."
      else
        store_pending_google_account google
        redirect_to new_session_path(email_address: google.email),
                    alert: "Já existe uma conta com este e-mail. Entre com a sua senha para vincular o Google. " \
                           "Se não lembra a senha, use \"Esqueci minha senha\" e, depois de entrar, " \
                           "vincule o Google no seu perfil."
      end
    end

    def sign_in_with_google(user)
      if user.suspended?
        redirect_to new_session_path, alert: "Esta conta está suspensa."
      else
        start_new_session_for user
        redirect_to after_authentication_url, notice: "Olá, #{user.name}!"
      end
    end
end
