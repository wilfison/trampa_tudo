class ApplicationMailer < ActionMailer::Base
  # Logo anexado inline (cid:), e não por URL: muitos clientes não mostram SVG e
  # o Outlook bloqueia imagem externa até a pessoa liberar. O escuro só aparece
  # no modo escuro dos clientes que leem prefers-color-scheme.
  LOGOS = {
    "logo.png" => "trampatudo-horizontal-email.png",
    "logo-escuro.png" => "trampatudo-horizontal-negativo-email.png"
  }.transform_values { |file| Rails.root.join("app/assets/images/brand", file).binread.freeze }.freeze

  # O PNG é 2x: exibido na metade da largura e da altura do cabeçalho IHDR.
  LOGO_SIZE = LOGOS["logo.png"].byteslice(16, 8).unpack("NN").map { |pixels| pixels / 2 }.freeze

  # Views de todo mailer juntas em app/views/mailers/<mailer>/, com os componentes.
  default template_path: -> { "mailers/#{mailer_name}" }

  layout "mailer"
  helper MailerHelper

  before_action :attach_logos

  # A conta foi excluída antes de o job rodar: não há mais a quem mandar. O
  # MailDeliveryJob repassa o erro ao rescue_from do mailer.
  rescue_from ActiveJob::DeserializationError do
  end

  private
    def attach_logos
      LOGOS.each { |name, content| attachments.inline[name] = content }
    end
end
