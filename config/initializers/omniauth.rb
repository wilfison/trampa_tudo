# Login com Google pelo OmniAuth. Sem as credenciais o provider nem é registrado:
# o botão some e o POST /auth/google_oauth2 cai na rota do app, que responde 404.
module GoogleLogin
  singleton_class.attr_accessor :enabled

  # Em test e com o mock de development o OmniAuth roda em modo de teste e nunca fala com o Google.
  def self.enabled_for?(env:, client_id:, client_secret:, mock_email:)
    env.test? || mock_email.present? || (client_id.present? && client_secret.present?)
  end

  # Conta de mentira para conferir as telas no navegador sem o Google (TT_GOOGLE_MOCK=email).
  def self.mock_auth(email)
    email = email.strip.downcase
    OmniAuth::AuthHash.new(provider: "google_oauth2", uid: "dev-#{Digest::SHA256.hexdigest(email).first(20)}",
                           info: { email:, name: "Pessoa do Google", email_verified: true })
  end
end

client_id = AppConfig.fetch_with_default("TT_GOOGLE_CLIENT_ID", :google, :client_id, default: nil)
client_secret = AppConfig.fetch_with_default("TT_GOOGLE_CLIENT_SECRET", :google, :client_secret, default: nil)
mock_email = ENV["TT_GOOGLE_MOCK"].presence if Rails.env.development?

GoogleLogin.enabled = GoogleLogin.enabled_for?(env: Rails.env, client_id:, client_secret:, mock_email:)

if GoogleLogin.enabled
  OmniAuth.config.logger = Rails.logger
  # O padrão levanta a exceção em development em vez de mandar para /auth/failure.
  OmniAuth.config.failure_raise_out_environments = []

  if Rails.env.test? || mock_email
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = GoogleLogin.mock_auth(mock_email) if mock_email
  elsif Rails.env.production?
    # Sem isto a redirect_uri usa o Host do pedido, que o cliente pode forjar.
    OmniAuth.config.full_host = "https://#{AppConfig.fetch("TT_APP_HOST", :app, :host)}"
  else
    OmniAuth.config.allowed_hosts = %w[ localhost 127.0.0.1 ]
  end

  Rails.application.config.middleware.use OmniAuth::Builder do
    provider :google_oauth2, client_id || "test-client-id", client_secret || "test-client-secret",
             scope: "email,profile", prompt: "select_account"
  end
end
