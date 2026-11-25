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
end
