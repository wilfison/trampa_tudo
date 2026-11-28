require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:maria) }

  test "new" do
    get new_password_path
    assert_response :success
  end

  test "create" do
    post passwords_path, params: { email_address: @user.email_address }
    assert_enqueued_email_with PasswordsMailer, :reset, args: [ @user ]
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "enviamos as instruções"
  end

  test "create for an unknown user redirects but sends no mail" do
    post passwords_path, params: { email_address: "missing-user@example.com" }
    assert_enqueued_emails 0
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "enviamos as instruções"
  end

  test "edit" do
    get edit_password_path(@user.password_reset_token)
    assert_response :success
  end

  test "edit with invalid password reset token" do
    get edit_password_path("invalid token")
    assert_redirected_to new_password_path

    follow_redirect!
    assert_notice "inválido ou expirou"
  end

  test "update" do
    assert_changes -> { @user.reload.password_digest } do
      put password_path(@user.password_reset_token), params: { password: "nova-senha", password_confirmation: "nova-senha" }
      assert_redirected_to new_session_path
    end

    follow_redirect!
    assert_notice "Senha redefinida"
  end

  test "update with non matching passwords" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "senha-um", password_confirmation: "senha-dois" }
      assert_redirected_to edit_password_path(token)
    end

    follow_redirect!
    assert_notice "Confirmação da senha não é igual a Senha"
  end

  test "update com senha em branco não troca a senha nem derruba sessões" do
    token = @user.password_reset_token
    @user.sessions.create!

    assert_no_changes -> { [ @user.reload.password_digest, @user.sessions.count ] } do
      put password_path(token), params: { password: "", password_confirmation: "" }
      assert_redirected_to edit_password_path(token)
    end

    follow_redirect!
    assert_notice "Informe a nova senha"
  end

  test "update com senha curta mostra o erro" do
    token = @user.password_reset_token

    put password_path(token), params: { password: "curta", password_confirmation: "curta" }

    follow_redirect!
    assert_notice "Senha é muito curto"
  end

  test "logado, o link vai para o e-mail da própria conta e volta ao perfil" do
    sign_in_as users(:rita)

    post passwords_path

    assert_enqueued_email_with PasswordsMailer, :reset, args: [ users(:rita) ]
    assert_enqueued_emails 1
    assert_redirected_to edit_profile_path
    assert_equal "Enviamos para o seu e-mail o link para definir a senha.", flash[:notice]
  end

  test "logado, o esqueci minha senha com e-mail segue o caminho de sempre" do
    sign_in_as users(:rita)

    post passwords_path, params: { email_address: @user.email_address }

    assert_enqueued_email_with PasswordsMailer, :reset, args: [ @user ]
    assert_redirected_to new_session_path
  end

  test "conta sem senha define a senha pelo link, que só vale uma vez" do
    @user.update_columns(password_digest: nil)
    token = @user.password_reset_token

    put password_path(token), params: { password: "nova-senha", password_confirmation: "nova-senha" }
    assert_redirected_to new_session_path

    post session_path, params: { email_address: @user.email_address, password: "nova-senha" }
    assert cookies[:session_id].present?

    get edit_password_path(token)
    assert_redirected_to new_password_path
  end

  private
    def assert_notice(text)
      assert_select "div", /#{text}/
    end
end
