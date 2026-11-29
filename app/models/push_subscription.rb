# Assinatura de Web Push de um navegador, presa à sessão de login em que foi
# feita: sair da conta apaga a assinatura (cascata no banco), e um celular
# compartilhado não mostra o aviso de uma conta para quem entrar depois.
class PushSubscription < ApplicationRecord
  # O servidor faz POST para o endpoint que o navegador mandou. Só os serviços de
  # push dos navegadores: qualquer outra URL faria do app um cliente HTTP a mando
  # de quem assina (SSRF).
  PUSH_SERVICE_HOSTS = %w[ fcm.googleapis.com push.services.mozilla.com notify.windows.com push.apple.com ].freeze
  # O aviso de prazo ou de candidatura perde o sentido depois de um dia.
  TTL = 1.day
  TIMEOUT = 5.seconds

  # Trocado nos testes: o Minitest 6 não tem stub.
  class_attribute :sender, default: WebPush

  belongs_to :user
  belongs_to :session

  normalizes :user_agent, with: ->(user_agent) { user_agent.truncate(255) }

  validates :endpoint, presence: true, length: { maximum: 2000 }
  validates :p256dh_key, :auth_key, presence: true, length: { maximum: 200 }
  validate :endpoint_from_push_service

  def deliver(message)
    sender.payload_send(message: message.to_json, endpoint:, p256dh: p256dh_key, auth: auth_key, vapid: Vapid.to_h,
                        ttl: TTL.to_i, urgency: "normal", open_timeout: TIMEOUT.to_i, read_timeout: TIMEOUT.to_i)
  end

  private
    def endpoint_from_push_service
      uri = URI.parse(endpoint.to_s)
      return if uri.is_a?(URI::HTTPS) && PUSH_SERVICE_HOSTS.any? { |host| uri.host == host || uri.host&.end_with?(".#{host}") }

      errors.add(:endpoint, :invalid)
    rescue URI::InvalidURIError
      errors.add(:endpoint, :invalid)
    end
end
