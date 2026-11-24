require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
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

  test "não troca o e-mail pelo perfil" do
    sign_in_as @user

    patch profile_path, params: { user: { name: "Maria", email_address: "outro@example.com" } }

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
