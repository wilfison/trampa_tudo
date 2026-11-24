class EmailVerificationsController < ApplicationController
  RATE_LIMITED = -> { redirect_to email_verification_path, alert: "Muitas tentativas. Tente de novo daqui a pouco." }

  before_action :redirect_verified_user
  # O before_action da autenticação roda antes, então o Current.user já existe.
  rate_limit to: 10, within: 3.minutes, only: :create, by: -> { Current.user.id }, with: RATE_LIMITED
  rate_limit to: 3, within: 15.minutes, only: :resend, by: -> { Current.user.id }, with: RATE_LIMITED

  def show
  end

  def create
    case result = Current.user.verify_email_code(params[:code])
    when :verified
      redirect_to after_authentication_url, notice: "E-mail confirmado."
    else
      flash.now[:alert] = failure_message(result)
      render :show, status: :unprocessable_content
    end
  end

  def resend
    EmailVerificationMailer.code(Current.user).deliver_later
    redirect_to email_verification_path, notice: "Enviamos um código novo para #{Current.user.email_address}."
  end

  private
    def redirect_verified_user
      redirect_to root_path, notice: "Seu e-mail já está confirmado." if Current.user.email_verified?
    end

    def failure_message(result)
      case result
      when :invalid
        left = Current.user.email_verification_attempts_left
        if left.zero?
          "Código incorreto. As tentativas acabaram: peça um novo código."
        else
          "Código incorreto. #{left == 1 ? 'Resta 1 tentativa' : "Restam #{left} tentativas"}."
        end
      when :expired then "O código venceu. Peça um novo código."
      when :too_many_attempts then "As tentativas com este código acabaram. Peça um novo código."
      else "Nenhum código pendente. Peça um novo código."
      end
    end
end
