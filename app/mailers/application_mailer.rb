class ApplicationMailer < ActionMailer::Base
  layout "mailer"

  # A conta foi excluída antes de o job rodar: não há mais a quem mandar. O
  # MailDeliveryJob repassa o erro ao rescue_from do mailer.
  rescue_from ActiveJob::DeserializationError do
  end
end
