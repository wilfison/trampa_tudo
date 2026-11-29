# Preview all emails at http://localhost:3000/rails/mailers/passwords_mailer
# Usuário só em memória: o preview não depende do que houver no banco de dev.
class PasswordsMailerPreview < ActionMailer::Preview
  # Preview this email at http://localhost:3000/rails/mailers/passwords_mailer/reset
  def reset
    user = User.new(name: "Maria Souza", email_address: "maria@example.com")
    user.define_singleton_method(:password_reset_token) { "token-de-exemplo" }
    PasswordsMailer.reset(user)
  end
end
