# Chaves VAPID do Web Push. Em production vêm das credentials (vapid.public_key,
# vapid.private_key, vapid.subject); sem elas, e em development e test, do ENV
# (TT_VAPID_*, no .env). Sem as duas chaves, o push fica desligado.
module Vapid
  extend self

  def public_key = resolve(:public_key, "TT_VAPID_PUBLIC_KEY")

  def private_key = resolve(:private_key, "TT_VAPID_PRIVATE_KEY")

  # Contato do app para o serviço de push (mailto: ou https:). O da Apple recusa o JWT sem ele.
  def subject
    resolve(:subject, "TT_VAPID_SUBJECT") || "mailto:#{Mail::Address.new(ActionMailer::Base.default[:from]).address}"
  end

  def configured?
    public_key.present? && private_key.present?
  end

  def to_h
    { subject:, public_key:, private_key: }
  end

  private
    # O credentials.yml.enc vale para todos os ambientes: só production o lê,
    # para development e test nunca usarem as chaves de produção.
    def resolve(name, env_key)
      credential = Rails.application.credentials.dig(:vapid, name) if Rails.env.production?
      credential.presence || ENV[env_key].presence
    end
end
