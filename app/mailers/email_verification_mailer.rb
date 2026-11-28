class EmailVerificationMailer < ApplicationMailer
  # O código é gerado aqui, quando o job roda, para não ir em claro nos
  # argumentos do job gravados pelo Solid Queue.
  def code(user)
    @user = user
    @code = user.generate_email_verification_code!
    mail subject: "Confirme seu e-mail no Trampa Tudo", to: user.email_address
  end

  def email_changed(user, previous_email)
    @user = user
    mail subject: "O e-mail da sua conta no Trampa Tudo foi trocado", to: previous_email
  end
end
