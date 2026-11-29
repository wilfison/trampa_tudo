require "test_helper"

class PasswordsMailerTest < ActionMailer::TestCase
  test "manda o link de redefinição no HTML e no texto" do
    user = users(:lucas)

    mail = PasswordsMailer.reset(user)

    assert_equal [ "lucas@example.com" ], mail.to
    link = mail.text_part.body.to_s[%r{http://\S+/senhas/\S+/redefinir}]
    assert link
    assert_includes mail.html_part.body.to_s, link
  end

  test "leva o logo como anexo inline" do
    mail = PasswordsMailer.reset(users(:lucas))

    logo = mail.attachments["logo.png"]
    assert logo.inline?
    assert_includes mail.html_part.body.to_s, "cid:#{logo.cid}"
  end
end
