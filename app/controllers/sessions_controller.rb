class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  RATE_LIMITED = -> { redirect_to new_session_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }

  rate_limit to: 10, within: 3.minutes, only: :create, with: RATE_LIMITED
  # Por conta: o limite por IP não segura chute de senha vindo de muitos IPs.
  # Digest: o e-mail não vai em claro para a chave do cache.
  rate_limit to: 10, within: 15.minutes, only: :create, name: "email", with: RATE_LIMITED,
             by: -> { Digest::SHA256.hexdigest(params[:email_address].to_s.strip.downcase) }

  def new
  end

  def create
    user = User.authenticate_by(email_address: credential(:email_address), password: credential(:password))

    if user&.suspended?
      redirect_to new_session_path, alert: "Esta conta está suspensa."
    elsif user
      # Antes da sessão: start_new_session_for apaga os dados pendentes do Google.
      notice = sign_in_notice(user, pending_google_account)
      start_new_session_for user
      redirect_to after_authentication_url, notice:
    else
      redirect_to new_session_path(email_address: credential(:email_address).presence), alert: "E-mail ou senha incorretos."
    end
  end

  def destroy
    terminate_session
    redirect_to root_path, status: :see_other, notice: "Você saiu da sua conta."
  end

  private
    # Quem voltou do Google com o e-mail desta conta e provou a senha vincula o Google.
    # Login em outra conta não vincula (start_new_session_for já apagou os dados).
    def sign_in_notice(user, google_account)
      if google_account&.email != user.email_address
        "Olá, #{user.name}!"
      elsif user.google_identity
        "Olá, #{user.name}! A conta do Google não foi vinculada: sua conta já está ligada a outra conta do Google."
      elsif user.link_google_account(google_account)
        "Olá, #{user.name}! Sua conta do Google foi vinculada."
      else
        "Olá, #{user.name}! A conta do Google não foi vinculada: ela já está ligada a outra conta."
      end
    end

    # Sempre String: sem o parâmetro o authenticate_by levanta ArgumentError, com hash o redirect
    # levanta UnfilteredParameters e com byte nulo o Postgres recusa a consulta. Tudo daria 500.
    def credential(name)
      value = params[name]
      value.is_a?(String) ? value.delete("\0") : ""
    end
end
