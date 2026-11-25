class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_session_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }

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
