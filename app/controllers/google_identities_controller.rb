# Vínculo do Google pedido no perfil. Vincular pede a senha atual: sem ela, quem
# estivesse com uma sessão roubada ligaria o próprio Google e manteria o acesso.
# Desvincular não pede: só tira uma forma de entrar, e a conta segue com a senha.
class GoogleIdentitiesController < ApplicationController
  # Mesma janela do login por conta: a tela confirma a senha atual, e um chute certo também vincula.
  rate_limit to: 10, within: 15.minutes, only: :create, by: -> { Current.user.id },
             with: -> { redirect_to edit_profile_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }
  before_action :set_google_account, only: %i[ new create ]

  def new
  end

  def create
    if Current.user.google_identity
      clear_pending_google_account
      redirect_to edit_profile_path, alert: "Sua conta já está vinculada a outra conta do Google."
    elsif @google_account.user_with_same_email.then { it && it != Current.user }
      # Repete a checagem do callback: alguém pode ter criado a conta com o e-mail nesse meio-tempo.
      clear_pending_google_account
      redirect_to edit_profile_path, alert: "Esta conta do Google usa o e-mail de outra conta do Trampa Tudo."
    elsif !Current.user.authenticate(params[:current_password].to_s)
      flash.now[:alert] = "Senha atual está incorreta."
      render :new, status: :unprocessable_content
    elsif Current.user.link_google_account(@google_account)
      clear_pending_google_account
      redirect_to edit_profile_path, notice: "Conta do Google vinculada."
    else
      clear_pending_google_account
      redirect_to edit_profile_path, alert: "Esta conta do Google já está vinculada a outra conta."
    end
  end

  def destroy
    identity = Current.user.google_identity

    if identity.nil?
      redirect_to edit_profile_path, status: :see_other
    elsif Current.user.can_unlink_identity?
      AuditEvent.record("identity.unlink", subject: Current.user) { identity.destroy }
      redirect_to edit_profile_path, status: :see_other, notice: "Conta do Google desvinculada."
    else
      redirect_to edit_profile_path, status: :see_other, alert: "Defina uma senha para poder desvincular."
    end
  end

  private
    def set_google_account
      @google_account = pending_google_account
      return if @google_account

      clear_pending_google_account
      redirect_to edit_profile_path, alert: "Sua sessão com o Google expirou. Tente de novo."
    end
end
