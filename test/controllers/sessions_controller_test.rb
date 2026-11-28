require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:maria) }

  test "new" do
    get new_session_path
    assert_response :success
  end

  test "create with valid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "password" }

    assert_redirected_to root_path
    assert cookies[:session_id]
  end

  test "create with invalid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "wrong" }

    assert_redirected_to new_session_path(email_address: @user.email_address)
    assert_nil cookies[:session_id]
  end

  test "create sem parâmetros volta ao login em vez de dar erro" do
    post session_path

    assert_redirected_to new_session_path
    assert_equal "E-mail ou senha incorretos.", flash[:alert]
  end

  test "create com e-mail em formato de hash ou com byte nulo volta ao login" do
    post session_path, params: { email_address: { a: "b" }, password: "x" }
    assert_redirected_to new_session_path

    post session_path, params: { email_address: "ma\0ria@example.com", password: "x\0" }
    assert_response :redirect
    assert_equal "E-mail ou senha incorretos.", flash[:alert]
  end

  test "layout mostra o menu do usuário logado" do
    sign_in_as(@user)

    get root_path

    assert_select ".site-user-menu", /Maria Souza/
  end

  test "destroy" do
    sign_in_as(@user)

    delete session_path

    assert_redirected_to root_path
    assert_empty cookies[:session_id]
  end

  test "limita o login a 10 tentativas em 3 minutos" do
    with_rate_limit_counting do
      11.times { post session_path, params: { email_address: "maria@example.com", password: "errada" } }
    end

    assert_redirected_to new_session_path
    assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
  end

  test "limita o login na mesma conta a 10 tentativas em 15 minutos, mesmo de IPs diferentes" do
    with_rate_limit_counting do
      10.times do |i|
        post session_path, params: { email_address: " Maria@example.com", password: "errada" },
                           env: { "REMOTE_ADDR" => "203.0.113.#{i}" }
      end
      assert_equal "E-mail ou senha incorretos.", flash[:alert]

      post session_path, params: { email_address: "maria@example.com", password: "password" },
                         env: { "REMOTE_ADDR" => "203.0.113.99" }
      assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
      assert cookies[:session_id].blank?

      post session_path, params: { email_address: users(:lucas).email_address, password: "password" },
                         env: { "REMOTE_ADDR" => "203.0.113.99" }
      assert cookies[:session_id].present?, "o limite de uma conta travou o login de outra"
    end
  end

  test "conta sem senha não entra por senha e recebe a mensagem genérica" do
    @user.update_columns(password_digest: nil)

    post session_path, params: { email_address: @user.email_address, password: "" }
    assert_redirected_to new_session_path(email_address: @user.email_address)
    assert_equal "E-mail ou senha incorretos.", flash[:alert]

    post session_path, params: { email_address: @user.email_address, password: "password" }
    assert_equal "E-mail ou senha incorretos.", flash[:alert]
    assert cookies[:session_id].blank?
  end

  test "entrar com a senha apaga os dados do Google pendentes de outra pessoa" do
    mock_google(email: "outra@gmail.com")
    sign_in_with_google
    assert session[:pending_google_account].present?

    post session_path, params: { email_address: "joao@example.com", password: "password" }

    assert_nil session[:pending_google_account]
    assert_not users(:joao).google_identity
  end

  test "voltar do Google com o e-mail da conta e entrar com a senha vincula o Google" do
    user = users(:joao)
    mock_google(uid: "700", email: "JOAO@example.com")

    assert_no_difference -> { Identity.count } do
      sign_in_with_google
    end
    assert_redirected_to new_session_path(email_address: "joao@example.com")
    assert_match "Entre com a sua senha para vincular o Google. Se não lembra a senha", flash[:alert]
    assert cookies[:session_id].blank?

    post session_path, params: { email_address: "joao@example.com", password: "errada" }
    assert_not user.reload.google_identity

    post session_path, params: { email_address: "joao@example.com", password: "password" }
    assert_equal "Olá, João Lima! Sua conta do Google foi vinculada.", flash[:notice]
    assert_equal "700", user.reload.google_identity.uid
    assert_nil session[:pending_google_account]
  end

  test "o vínculo pelo login confirma o e-mail ainda não confirmado" do
    user = users(:lucas)
    mock_google(uid: "701", email: user.email_address)
    sign_in_with_google
    user.generate_email_verification_code!

    post session_path, params: { email_address: user.email_address, password: "password" }

    assert user.reload.email_verified?
    assert_nil user.email_verification_code_digest
  end

  test "entrar em outra conta ou depois de 15 minutos não vincula" do
    mock_google(uid: "702", email: "joao@example.com")
    sign_in_with_google

    post session_path, params: { email_address: "ana.costa@example.com", password: "password" }
    assert_equal "Olá, Ana Costa!", flash[:notice]
    assert_not users(:ana).reload.google_identity
    delete session_path

    sign_in_with_google
    travel 16.minutes do
      post session_path, params: { email_address: "joao@example.com", password: "password" }
      assert_equal "Olá, João Lima!", flash[:notice]
      assert_not users(:joao).reload.google_identity
    end
  end

  test "conta que já tem outro Google não vincula e recebe o motivo certo" do
    mock_google(uid: "706", email: "joao@example.com")
    sign_in_with_google
    Identity.create!(user: users(:joao), provider: Identity::GOOGLE, uid: "707")

    post session_path, params: { email_address: "joao@example.com", password: "password" }

    assert_match "sua conta já está ligada a outra conta do Google", flash[:notice]
    assert_equal "707", users(:joao).reload.google_identity.uid
  end

  test "conta suspensa não vincula" do
    mock_google(uid: "703", email: "paulo@example.com")
    sign_in_with_google

    post session_path, params: { email_address: "paulo@example.com", password: "password" }

    assert_equal "Esta conta está suspensa.", flash[:alert]
    assert_not users(:paulo).google_identity
  end

  test "conta do Google vinculada a outra conta no meio do caminho só entra" do
    mock_google(uid: "704", email: "joao@example.com")
    sign_in_with_google
    Identity.create!(user: users(:ana), provider: Identity::GOOGLE, uid: "704")

    post session_path, params: { email_address: "joao@example.com", password: "password" }

    assert_equal "Olá, João Lima! A conta do Google não foi vinculada: ela já está ligada a outra conta.",
                 flash[:notice]
    assert_not users(:joao).reload.google_identity
  end

  test "conta já vinculada a outra conta do Google não é chamada a vincular de novo" do
    mock_google(uid: "705", email: "maria@example.com")

    sign_in_with_google

    assert_redirected_to new_session_path(email_address: "maria@example.com")
    assert_equal "Esta conta já está vinculada a outra conta do Google. Entre com ela ou com a sua senha.", flash[:alert]
    assert_nil session[:pending_google_account]
  end

  test "conta suspensa não entra" do
    post session_path, params: { email_address: "paulo@example.com", password: "password" }

    assert_redirected_to new_session_path
    assert_equal "Esta conta está suspensa.", flash[:alert]
    assert cookies[:session_id].blank?
  end

  test "sessão de conta suspensa deixa de valer" do
    user = users(:maria)
    sign_in_as user
    user.update_columns(suspended_at: Time.current)

    get edit_profile_path

    assert_redirected_to new_session_path
  end

  test "sessão sem uso há mais de 30 dias deixa de valer" do
    sign_in_as users(:maria)
    Current.session.update_columns(updated_at: (Session::LIFETIME + 1.minute).ago)

    get edit_profile_path

    assert_redirected_to new_session_path
  end

  test "usar a sessão renova o prazo, no máximo uma vez por dia" do
    sign_in_as users(:maria)
    session = Current.session
    session.update_columns(updated_at: 2.days.ago)

    get edit_profile_path

    assert_response :success
    assert_operator session.reload.updated_at, :>, 1.minute.ago
    cookie = Array(response.headers["Set-Cookie"]).join("\n")[/^session_id=.*$/]
    expires = Time.zone.parse(cookie[/expires=([^;]+)/i, 1])
    assert_in_delta Session::LIFETIME.from_now, expires, 1.minute

    renewed_at = session.updated_at
    get edit_profile_path

    assert_equal renewed_at, session.reload.updated_at
  end

  test "o cookie do login vence com a sessão" do
    post session_path, params: { email_address: @user.email_address, password: "password" }

    cookie = Array(response.headers["Set-Cookie"]).join("\n")[/^session_id=.*$/]
    expires = Time.zone.parse(cookie[/expires=([^;]+)/i, 1])
    assert_in_delta Session::LIFETIME.from_now, expires, 1.minute
  end
end
