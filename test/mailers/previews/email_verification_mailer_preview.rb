# Preview all emails at http://localhost:3000/rails/mailers/email_verification_mailer
# Usuário só em memória: gerar o código gravaria no banco de dev.
class EmailVerificationMailerPreview < ActionMailer::Preview
  # Preview this email at http://localhost:3000/rails/mailers/email_verification_mailer/code
  def code
    user = preview_user
    user.define_singleton_method(:generate_email_verification_code!) { "123456" }
    EmailVerificationMailer.code(user)
  end

  # Preview this email at http://localhost:3000/rails/mailers/email_verification_mailer/email_changed
  def email_changed
    EmailVerificationMailer.email_changed(preview_user, "antigo@example.com")
  end

  private
    def preview_user
      User.new(name: "Maria Souza", email_address: "maria@example.com")
    end
end
