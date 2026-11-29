require "test_helper"

class MailerHelperTest < ActionView::TestCase
  test "todo estilo escuro tem um estilo claro, que põe a classe no elemento" do
    assert_empty MailerHelper::MAIL_DARK_STYLES.keys - MailerHelper::MAIL_STYLES.keys
  end

  test "o estilo escuro vence o inline e vale também no Outlook.com" do
    css = mail_dark_css

    assert_includes css, ".mail-card { background-color: #1C1C1C !important;"
    assert_includes css, "[data-ogsc] .mail-logo-dark { display: block !important;"
  end

  test "mail_attrs junta a classe, o estilo e o estilo extra" do
    attrs = mail_attrs(:paragraph_muted, style: "text-align: center;")

    assert_equal "mail-paragraph-muted", attrs[:class]
    assert attrs[:style].end_with?("line-height: 1.5; text-align: center;")
  end
end
