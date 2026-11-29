require "test_helper"

class MailerPreviewsTest < ActionMailer::TestCase
  test "toda action de mailer tem preview" do
    Rails.application.eager_load!

    ApplicationMailer.descendants.each do |mailer|
      preview = "#{mailer.name}Preview".safe_constantize
      assert preview, "falta #{mailer.name}Preview em test/mailers/previews/"
      assert_empty mailer.action_methods.to_a - preview.emails, "#{preview} sem preview para essas actions"
    end
  end

  # O ApplicationMailer procura em app/views/mailers/<mailer>/; o gerador do Rails cria fora.
  test "as views de mailer ficam em app/views/mailers" do
    assert_empty Rails.root.glob("app/views/*_mailer").map { |dir| dir.relative_path_from(Rails.root).to_s }
  end

  test "todo preview renderiza HTML e texto com o layout" do
    ActionMailer::Preview.all.each do |preview|
      preview.emails.each do |email|
        mail = preview.call(email)

        html = mail.html_part.body.to_s
        assert_includes html, "vagas e carreiras", "#{preview.preview_name}/#{email} sem o rodapé"
        # O preview troca o cid: do anexo inline por data:, para a imagem aparecer no navegador.
        assert_includes html, 'src="data:image/png;base64,', "#{preview.preview_name}/#{email} sem o logo"
        assert_includes mail.text_part.body.to_s, "vagas e carreiras"
      end
    end
  end
end
