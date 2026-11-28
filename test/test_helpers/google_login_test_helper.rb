# O OmniAuth roda em modo de teste (config/initializers/omniauth.rb): o POST que
# inicia o login redireciona direto para o callback com a conta daqui.
module GoogleLoginTestHelper
  def mock_google(uid: "100000000000000000099", email: "nova@gmail.com", name: "Nova Pessoa", email_verified: true)
    OmniAuth.config.mock_auth[:google_oauth2] =
      OmniAuth::AuthHash.new(provider: "google_oauth2", uid:, info: { email:, name:, email_verified: })
  end

  def mock_google_identity(identity, **)
    mock_google(uid: identity.uid, email: identity.user.email_address, name: identity.user.name, **)
  end

  # Símbolo no lugar da conta: o OmniAuth trata como falha (ex.: :access_denied).
  def mock_google_failure(error = :access_denied)
    OmniAuth.config.mock_auth[:google_oauth2] = error
  end

  # Ida e volta do Google, parando na resposta do callback.
  def sign_in_with_google
    post google_login_path
    follow_redirect!
  end
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include GoogleLoginTestHelper

  teardown { OmniAuth.config.mock_auth.delete(:google_oauth2) }
end

ActiveSupport.on_load(:action_dispatch_system_test_case) do
  include GoogleLoginTestHelper

  teardown { OmniAuth.config.mock_auth.delete(:google_oauth2) }
end
