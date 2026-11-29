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

  test "leva os logos claro e escuro como anexos inline" do
    mail = PasswordsMailer.reset(users(:lucas))
    html = mail.html_part.body.to_s

    %w[logo.png logo-escuro.png].each do |name|
      logo = mail.attachments[name]
      assert logo.inline?, "#{name} não está inline"
      assert_includes html, "cid:#{logo.cid}"
    end
  end

  test "tem o modo escuro" do
    html = PasswordsMailer.reset(users(:lucas)).html_part.body.to_s

    assert_includes html, %(<meta content="light dark" name="color-scheme">)
    assert_includes html, "@media (prefers-color-scheme: dark)"
    assert_includes html, "[data-ogsc] .mail-card"
    assert_includes html, %(class="mail-card")
  end
end
