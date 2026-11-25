# Trocar o e-mail pede a senha atual: sem ela, uma sessão roubada trocaria o
# e-mail e depois redefiniria a senha.
class ProfilesController < ApplicationController
  before_action :set_user
  # Limita o chute da senha atual por quem estiver com uma sessão roubada.
  rate_limit to: 10, within: 3.minutes, only: :update, by: -> { Current.user.id },
             with: -> { redirect_to edit_profile_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }

  def edit
  end

  def update
    # Current.user ainda tem os dados de antes do update: perfil já completo é
    # chave de retorno esquecida de um fluxo abandonado, não um fluxo em andamento.
    clear_profile_completion_return if Current.user.profile_complete?
    @user.assign_attributes(profile_params)

    if email_change_authorized? && @user.save
      if @user.saved_change_to_email_address?
        after_email_change
        redirect_to email_verification_path, status: :see_other,
                                             notice: "Perfil atualizado. Enviamos um código para o novo e-mail."
      elsif completing_profile?
        redirect_to_next_profile_step @user, notice: "Perfil atualizado.", status: :see_other
      else
        redirect_to edit_profile_path, notice: "Perfil atualizado.", status: :see_other
      end
    else
      render :edit, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    # Outra conta pegou o mesmo e-mail entre a validação e o UPDATE.
    @user.errors.add(:email_address, :taken)
    render :edit, status: :unprocessable_content
  end

  private
    def set_user
      # Instância própria: um update inválido não altera o Current.user do cabeçalho.
      @user = User.find(Current.user.id)
    end

    def profile_params
      params.expect(user: %i[ name email_address phone locality_id bio ])
    end

    def after_email_change
      EmailVerificationMailer.email_changed(@user, @user.email_address_before_last_save).deliver_later
      @user.sessions.where.not(id: Current.session.id).destroy_all
      EmailVerificationMailer.code(@user).deliver_later
    end

    # Valida antes para os erros dos outros campos aparecerem junto com o da senha.
    def email_change_authorized?
      return true unless @user.email_address_changed?
      return true if @user.authenticate(params.dig(:user, :current_password).to_s)

      @user.validate
      @user.errors.add(:base, :wrong_current_password)
      false
    end
end
