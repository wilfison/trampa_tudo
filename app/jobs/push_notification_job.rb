# Manda o push de uma Notification a cada aparelho do destinatário. Sem retry:
# o push complementa o e-mail, e tentar de novo repetiria o aviso nos aparelhos
# que já o receberam.
class PushNotificationJob < ApplicationJob
  # A conta, a vaga ou a candidatura foi apagada antes de o job rodar.
  discard_on ActiveJob::DeserializationError

  def perform(notification_class, record)
    return unless Vapid.configured?

    notification_type = notification_class.constantize
    raise ArgumentError, "não é uma Notification: #{notification_class}" unless notification_type < Notification

    notification = notification_type.new(record)
    return unless notification.deliverable_by_push?

    message = notification.push_message
    notification.recipient.push_subscriptions.find_each do |subscription|
      subscription.deliver(message)
    # 401/403: assinatura feita com outra chave VAPID (as chaves foram trocadas). O
    # push.js assina de novo, com a chave nova, na próxima página com login.
    rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription, WebPush::Unauthorized
      subscription.destroy!
    rescue StandardError => error
      Rails.error.report(error, handled: true, context: { push_subscription_id: subscription.id })
    end
  end
end
