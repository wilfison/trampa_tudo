# Conta do Google que voltou do login, já conferida. O uid identifica a conta; o
# e-mail só decide entre criar a conta e pedir a senha da conta que já o usa.
class GoogleAccount
  attr_reader :uid, :email, :name

  # A gem só preenche info.email com o e-mail confirmado pelo Google (o outro fica
  # em info.unverified_email, que o app não usa). email_verified confere de novo.
  def self.from_auth(auth)
    return unless auth.is_a?(OmniAuth::AuthHash) && auth.provider == Identity::GOOGLE

    info = auth.info
    return if auth.uid.blank? || info.nil? || info.email.blank? || info.email_verified != true

    new(uid: auth.uid.to_s, email: info.email, name: info.name)
  end

  def initialize(uid:, email:, name:)
    @uid = uid
    @email = email.to_s.strip.downcase
    @name = name.to_s.squish.presence
  end

  def identity
    Identity.find_by(provider: Identity::GOOGLE, uid:)
  end
end
