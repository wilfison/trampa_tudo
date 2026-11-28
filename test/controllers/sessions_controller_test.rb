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
