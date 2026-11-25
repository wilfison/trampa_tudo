require "test_helper"

class EmailVerificationMailerTest < ActionMailer::TestCase
  test "manda um código que confirma o e-mail" do
    user = users(:lucas)

    mail = EmailVerificationMailer.code(user)

    assert_equal [ "lucas@example.com" ], mail.to
    code = mail.text_part.body.to_s[/\b\d{6}\b/]
    assert code
    assert_includes mail.html_part.body.to_s, code
    assert_not_includes mail.subject, code
    assert_equal :verified, user.reload.verify_email_code(code)
  end

  test "e-mail na fila de uma conta já excluída é descartado sem erro" do
    user = users(:lucas)
    EmailVerificationMailer.code(user).deliver_later
    user.destroy!

    assert_nothing_raised { perform_enqueued_jobs }
    assert_emails 0
  end

  test "avisa o endereço antigo da troca de e-mail" do
    user = users(:maria)
    user.email_address = "maria.nova@example.com"

    mail = EmailVerificationMailer.email_changed(user, "maria@example.com")

    assert_equal [ "maria@example.com" ], mail.to
    assert_includes mail.text_part.body.to_s, "maria.nova@example.com"
  end
end
