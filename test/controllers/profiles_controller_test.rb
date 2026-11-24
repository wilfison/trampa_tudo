require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup { @user = users(:maria) }

  test "exige login" do
    get edit_profile_path

    assert_redirected_to new_session_path
  end

  test "edit mostra os dados do usuário logado" do
    sign_in_as @user

    get edit_profile_path

    assert_response :success
    assert_select "input[name='user[name]'][value='Maria Souza']"
    assert_select "input[name='user[phone]'][value='(93) 99123-4567']"
  end

  test "atualiza o próprio perfil" do
    sign_in_as @user

    patch profile_path, params: { user: {
      name: "Maria S.", phone: "93 98888-7777", locality_id: localities(:pacoval).id, bio: "Faço bolos."
    } }

    assert_redirected_to edit_profile_path
    @user.reload
    assert_equal "Maria S.", @user.name
    assert_equal "+5593988887777", @user.phone
    assert_equal localities(:pacoval), @user.locality
    assert_equal "Faço bolos.", @user.bio
  end

  test "salvar sem trocar o e-mail não pede senha nem desfaz a verificação" do
    sign_in_as @user

    assert_no_enqueued_emails do
      patch profile_path, params: { user: { name: "Maria", email_address: "Maria@Example.com " } }
    end

    assert_redirected_to edit_profile_path
    assert @user.reload.email_verified?
  end

  test "troca o e-mail com a senha atual e pede a confirmação do novo" do
    sign_in_as @user

    other_session = @user.sessions.create!

    assert_enqueued_email_with EmailVerificationMailer, :code, args: [ @user ] do
      assert_enqueued_email_with EmailVerificationMailer, :email_changed, args: [ @user, "maria@example.com" ] do
        patch profile_path, params: { user: { email_address: "maria.nova@example.com", current_password: "password" } }
      end
    end

    assert_redirected_to email_verification_path
    assert_not Session.exists?(other_session.id)
    assert cookies[:session_id].present?
    get edit_profile_path
    assert_response :success
    @user.reload
    assert_equal "maria.nova@example.com", @user.email_address
    assert_not @user.email_verified?
  end

  test "não troca o e-mail com a senha errada" do
    sign_in_as @user

    assert_no_enqueued_emails do
      patch profile_path, params: { user: { email_address: "maria.nova@example.com", current_password: "errada" } }
    end

    assert_response :unprocessable_content
    assert_select ".alert-danger", /Senha atual está incorreta/
    assert_select "input.is-invalid#user_current_password"
    @user.reload
    assert_equal "maria@example.com", @user.email_address
    assert @user.email_verified?
  end

  test "não troca para um e-mail de outra conta" do
    sign_in_as @user

    patch profile_path, params: { user: { email_address: "joao@example.com", current_password: "password" } }

    assert_response :unprocessable_content
    assert_select ".alert-danger", /E-mail já está em uso/
    assert_equal "maria@example.com", @user.reload.email_address
  end

  test "celular inválido mostra o erro" do
    sign_in_as @user

    patch profile_path, params: { user: { phone: "1234" } }

    assert_response :unprocessable_content
    assert_select ".alert-danger", /celular com DDD/
    assert_equal "+5593991234567", @user.reload.phone
  end
end
