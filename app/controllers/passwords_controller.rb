class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token, only: %i[ edit update ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
    redirect_to authenticated? ? edit_profile_path : new_password_path,
                alert: "Muitas tentativas. Tente de novo daqui a pouco."
  }

  def new
  end

  def create
    # O "Definir senha" do perfil não manda e-mail: o link vai para o da própria conta.
    if authenticated? && params[:email_address].blank?
      PasswordsMailer.reset(Current.user).deliver_later
      return redirect_to edit_profile_path, notice: "Enviamos para o seu e-mail o link para definir a senha."
    end

    if user = User.find_by(email_address: params[:email_address])
      PasswordsMailer.reset(user).deliver_later
    end

    redirect_to new_session_path,
                notice: "Se existir uma conta com esse e-mail, enviamos as instruções para redefinir a senha."
  end

  def edit
  end

  def update
    # O has_secure_password ignora senha em branco num update: sem esta
    # checagem, o update "daria certo" sem trocar a senha.
    if params[:password].blank?
      redirect_to edit_password_path(params[:token]), alert: "Informe a nova senha."
    elsif reset_password
      redirect_to new_session_path, notice: "Senha redefinida. Entre com a nova senha."
    else
      redirect_to edit_password_path(params[:token]), alert: @user.errors.full_messages.to_sentence
    end
  end

  private
    def reset_password
      AuditEvent.record("password.reset", subject: @user, actor: @user) do
        @user.update(params.permit(:password, :password_confirmation)) && @user.sessions.destroy_all
      end
    end

    def set_user_by_token
      @user = User.find_by_password_reset_token!(params[:token])
    rescue ActiveSupport::MessageVerifier::InvalidSignature
      redirect_to new_password_path, alert: "O link para redefinir a senha é inválido ou expirou."
    end
end
