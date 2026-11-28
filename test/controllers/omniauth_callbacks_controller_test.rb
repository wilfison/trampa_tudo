require "test_helper"

class OmniauthCallbacksControllerTest < ActionDispatch::IntegrationTest
  test "o login mostra o botão do Google" do
    get new_session_path

    assert_select "form[action='#{google_login_path}'][method=post][data-turbo=false] button", text: /Entrar com Google/
  end

  test "sem o login com Google ligado o botão não aparece" do
    GoogleLogin.enabled = false
    get new_session_path

    assert_select "form[action='#{google_login_path}']", count: 0
  ensure
    GoogleLogin.enabled = true
  end

  test "conta vinculada entra com o Google e volta para onde estava" do
    identity = identities(:maria_google)
    mock_google_identity(identity)
    get my_job_postings_path

    sign_in_with_google

    assert_redirected_to my_job_postings_url
    assert_equal "Olá, Maria Souza!", flash[:notice]
    assert cookies[:session_id].present?
    assert_equal identity.user, Session.order(:created_at).last.user
  end

  test "entrar com o Google não muda o nome nem o e-mail da conta" do
    identity = identities(:maria_google)
    mock_google(uid: identity.uid, email: "outro@gmail.com", name: "Outro Nome")

    sign_in_with_google

    assert_equal "Olá, Maria Souza!", flash[:notice]
    assert_equal [ "Maria Souza", "maria@example.com" ], identity.user.reload.values_at(:name, :email_address)
  end

  test "conta suspensa não entra pelo Google" do
    identity = Identity.create!(user: users(:paulo), provider: Identity::GOOGLE, uid: "300")
    mock_google_identity(identity)

    sign_in_with_google

    assert_redirected_to new_session_path
    assert_equal "Esta conta está suspensa.", flash[:alert]
    assert cookies[:session_id].blank?
  end

  test "e-mail não confirmado pelo Google não entra" do
    mock_google_identity(identities(:maria_google), email_verified: false)

    sign_in_with_google

    assert_google_failure
  end

  test "volta do Google sem e-mail ou sem uid não entra" do
    [ { email: nil }, { uid: nil } ].each do |missing|
      mock_google(uid: identities(:maria_google).uid, email: "maria@example.com", **missing)

      sign_in_with_google

      assert_google_failure
    end
  end

  test "cancelar no Google ou falha do OmniAuth volta ao login com aviso" do
    mock_google_failure(:access_denied)

    sign_in_with_google
    assert_redirected_to %r{/auth/failure\?message=access_denied}

    follow_redirect!
    assert_google_failure
  end

  test "abrir o callback ou a falha à mão não dá erro" do
    get google_login_failure_path
    assert_google_failure

    get google_login_callback_path(provider: "google_oauth2")
    assert_google_failure
  end

  test "conta do Google sem vínculo nem conta com o e-mail vai concluir o cadastro, sem criar nada" do
    mock_google

    assert_no_difference [ "User.count", "Identity.count" ] do
      sign_in_with_google
    end

    assert_redirected_to new_google_registration_path
    assert cookies[:session_id].blank?
  end

  test "limita a volta do Google a 10 em 3 minutos" do
    mock_google_identity(identities(:maria_google))

    with_rate_limit_counting do
      10.times do
        sign_in_with_google
        assert_equal "Olá, Maria Souza!", flash[:notice]
        delete session_path
      end

      sign_in_with_google
      assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
    end
  end

  test "liga o login com Google em test, com o mock ou com as duas credenciais" do
    production = ActiveSupport::EnvironmentInquirer.new("production")

    assert GoogleLogin.enabled_for?(env: Rails.env, client_id: nil, client_secret: nil, mock_email: nil)
    assert GoogleLogin.enabled_for?(env: production, client_id: "id", client_secret: "segredo", mock_email: nil)
    assert GoogleLogin.enabled_for?(env: ActiveSupport::EnvironmentInquirer.new("development"),
                                    client_id: nil, client_secret: nil, mock_email: "a@example.com")
    assert_not GoogleLogin.enabled_for?(env: production, client_id: "id", client_secret: nil, mock_email: nil)
  end

  private
    def assert_google_failure
      assert_redirected_to new_session_path
      assert_equal "Não foi possível entrar com o Google. Tente de novo ou use e-mail e senha.", flash[:alert]
      assert cookies[:session_id].blank?
    end
end
