class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  before_action :redirect_signed_in_user
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_registration_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }

  def new
    @user = User.new
  end

  def create
    @user = User.new(registration_params)

    if @user.save(context: :registration)
      start_new_session_for @user
      EmailVerificationMailer.code(@user).deliver_later
      redirect_to email_verification_path, notice: "Conta criada. Enviamos um código para o seu e-mail."
    else
      render :new, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    # Dois cadastros simultâneos com o mesmo e-mail passam na validação; o
    # índice único barra o segundo.
    @user.errors.add(:email_address, :taken)
    render :new, status: :unprocessable_content
  end

  private
    def registration_params
      params.expect(user: %i[ name email_address password password_confirmation phone locality_id
                                   terms_of_service ])
    end

    def redirect_signed_in_user
      redirect_to root_path if authenticated?
    end
end
