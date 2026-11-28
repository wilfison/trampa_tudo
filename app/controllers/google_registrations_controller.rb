# Conclusão do cadastro de quem voltou do Google sem conta: o Google não dá a
# localidade nem o aceite dos termos. A conta só nasce aqui, sem senha e com o
# e-mail já confirmado. E-mail e uid vêm da sessão, nunca do formulário.
class GoogleRegistrationsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_session_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }
  before_action :redirect_signed_in_user
  before_action :set_google_account

  def new
    @user = User.new(name: @google_account.name)
  end

  def create
    @user = User.new(registration_params.merge(email_address: @google_account.email, email_verified_at: Time.current))
    @user.identities.build(provider: Identity::GOOGLE, uid: @google_account.uid)

    if @user.save(context: :google_registration)
      start_new_session_for @user
      redirect_to after_authentication_url, notice: "Conta criada. Olá, #{@user.name}!"
    elsif account_taken?
      redirect_to_existing_account
    else
      render :new, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    redirect_to_existing_account
  end

  private
    def registration_params
      params.expect(user: %i[ name locality_id phone terms_of_service ])
    end

    def set_google_account
      @google_account = pending_google_account
      return if @google_account

      clear_pending_google_account
      redirect_to new_session_path, alert: "Sua sessão com o Google expirou. Tente de novo."
    end

    def redirect_signed_in_user
      redirect_to root_path if authenticated?
    end

    # Outra conta pegou o e-mail ou o vínculo entre a volta do Google e o envio.
    def account_taken?
      @user.errors.of_kind?(:email_address, :taken) || @user.errors.include?(:identities)
    end

    # Conta do Google já vinculada (outra aba): é só entrar com o Google. E-mail já usado: os dados
    # ficam na sessão, e entrar com a senha da conta desse e-mail vincula o Google.
    def redirect_to_existing_account
      if @google_account.identity
        clear_pending_google_account
        redirect_to new_session_path, alert: "Esta conta do Google já tem conta no Trampa Tudo. Entre com o Google."
      else
        redirect_to new_session_path(email_address: @google_account.email),
                    alert: "Já existe uma conta com este e-mail. Entre com a sua senha para vincular o Google."
      end
    end
end
