class PasswordsMailer < ApplicationMailer
  def reset(user)
    @user = user
    @token = user.password_reset_token
    mail subject: "Redefina sua senha no Trampa Tudo", to: user.email_address
  end
end
