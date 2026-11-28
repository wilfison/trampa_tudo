# Trocar o e-mail e excluir a conta pedem a senha atual: sem ela, uma sessão
# roubada trocaria o e-mail e depois redefiniria a senha, ou apagaria a conta.
class ProfilesController < ApplicationController
  before_action :set_user
  # Limita o chute da senha atual por quem estiver com uma sessão roubada.
  # Contadores separados: editar o perfil várias vezes não pode travar a exclusão da conta.
  rate_limit to: 10, within: 3.minutes, only: :update, by: -> { Current.user.id },
             with: -> { redirect_to edit_profile_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }
  rate_limit to: 10, within: 3.minutes, only: :destroy, by: -> { Current.user.id }, name: "destroy",
             with: -> { redirect_to edit_profile_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }

  def edit
  end

  def update
    # Current.user ainda tem os dados de antes do update: perfil já completo é
    # chave de retorno esquecida de um fluxo abandonado, não um fluxo em andamento.
    clear_profile_completion_return if Current.user.profile_complete?
    @user.assign_attributes(profile_params)

    if email_change_authorized? && save_profile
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

  # Apaga também as sessões, as vagas (com as candidaturas que receberam) e as
  # candidaturas da pessoa, pelos dependent: :destroy do User.
  def destroy
    if !@user.password_set?
      redirect_to edit_profile_path, status: :see_other, alert: "Defina uma senha para excluir a conta."
    elsif @user.authenticate(params[:current_password].to_s)
      # A sessão atual cai na cascata; o cookie só sai depois que a exclusão deu certo.
      AuditEvent.record("account.destroy", subject: @user, actor: nil, ip_address: nil, **moderated_job_postings) do
        @user.destroy!
      end
      clear_profile_completion_return
      cookies.delete(:session_id)
      redirect_to root_path, status: :see_other, notice: "Sua conta foi excluída."
    else
      redirect_to edit_profile_path, status: :see_other,
                                     alert: "Senha atual está incorreta. A conta não foi excluída."
    end
  end

  private
    def set_user
      # Instância própria: um update inválido não altera o Current.user do cabeçalho.
      @user = User.find(Current.user.id)
    end

    def profile_params
      params.expect(user: %i[ name email_address phone locality_id bio ])
    end

    # A cascata apaga as vagas encerradas pela moderação e as denúncias delas: fica a contagem.
    def moderated_job_postings
      moderated = @user.job_postings.where(closed_by_admin: true)
      return {} if moderated.none?

      { moderated_job_postings: moderated.count, reports: Report.where(job_posting: moderated).count }
    end

    def save_profile
      User.transaction do
        @user.save.tap do |saved|
          if saved && @user.saved_change_to_email_address?
            AuditEvent.record("account.email_change", subject: @user, from: @user.email_address_before_last_save,
                                                      to: @user.email_address)
          end
        end
      end
    end

    def after_email_change
      EmailVerificationMailer.email_changed(@user, @user.email_address_before_last_save).deliver_later
      @user.sessions.where.not(id: Current.session.id).destroy_all
      EmailVerificationMailer.code(@user).deliver_later
    end

    # Valida antes para os erros dos outros campos aparecerem junto com o da senha.
    def email_change_authorized?
      return true unless @user.email_address_changed?
      return true if @user.password_set? && @user.authenticate(params.dig(:user, :current_password).to_s)

      @user.validate
      @user.errors.add(:base, @user.password_set? ? :wrong_current_password : :password_required_for_email_change)
      false
    end
end
