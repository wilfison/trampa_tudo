class ApplicationMailer < ActionMailer::Base
  # Logo anexado inline (cid:), e não por URL: muitos clientes não mostram SVG e
  # o Outlook bloqueia imagem externa até a pessoa liberar.
  LOGO = Rails.root.join("app/assets/images/brand/trampatudo-horizontal-email.png").binread.freeze

  layout "mailer"
  helper MailerHelper

  before_action :attach_logo

  # A conta foi excluída antes de o job rodar: não há mais a quem mandar. O
  # MailDeliveryJob repassa o erro ao rescue_from do mailer.
  rescue_from ActiveJob::DeserializationError do
  end

  private
    def attach_logo
      attachments.inline["logo.png"] = LOGO
    end
end
