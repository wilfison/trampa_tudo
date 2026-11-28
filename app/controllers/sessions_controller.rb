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
    user = User.authenticate_by(params.permit(:email_address, :password))

    if user&.suspended?
      redirect_to new_session_path, alert: "Esta conta está suspensa."
    elsif user
      start_new_session_for user
      redirect_to after_authentication_url, notice: "Olá, #{user.name}!"
    else
      redirect_to new_session_path(email_address: params[:email_address]), alert: "E-mail ou senha incorretos."
    end
  end

  def destroy
    terminate_session
    redirect_to root_path, status: :see_other, notice: "Você saiu da sua conta."
  end
end
