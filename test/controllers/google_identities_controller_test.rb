require "test_helper"

class GoogleIdentitiesControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:joao) }

  test "o perfil oferece vincular a conta do Google, fora do form do perfil" do
    sign_in_as @user
    get edit_profile_path

    assert_select "form[action='#{google_login_path}'] button", text: /Vincular conta do Google/
    assert_select "form[action='#{profile_path}'] form", count: 0
  end

  test "vincula com a senha atual e confirma o e-mail igual" do
    @user.update_columns(email_verified_at: nil)
    sign_in_as @user
    mock_google(uid: "900", email: "joao@example.com")

    sign_in_with_google
    assert_redirected_to new_google_identity_path
    follow_redirect!
    assert_select "strong", text: "joao@example.com"

    post google_identity_path, params: { current_password: "password" }

    assert_redirected_to edit_profile_path
    assert_equal "Conta do Google vinculada.", flash[:notice]
    assert_equal "900", @user.reload.google_identity.uid
    assert @user.email_verified?
    assert_nil session[:pending_google_account]
  end

  test "vincula conta do Google de outro e-mail sem mudar o e-mail da conta" do
    sign_in_as @user
    mock_google(uid: "901", email: "joao.lima@gmail.com")
    sign_in_with_google

    post google_identity_path, params: { current_password: "password" }

    assert_equal "901", @user.reload.google_identity.uid
    assert_equal "joao@example.com", @user.email_address
  end

  test "com a senha errada não vincula" do
    sign_in_as @user
    mock_google(uid: "902")
    sign_in_with_google

    post google_identity_path, params: { current_password: "errada" }

    assert_response :unprocessable_content
    assert_select ".alert", text: /Senha atual está incorreta/
    assert_nil @user.reload.google_identity
  end

  test "sem os dados do Google ou depois de 15 minutos volta ao perfil" do
    sign_in_as @user
    get new_google_identity_path
    assert_redirected_to edit_profile_path
    assert_equal "Sua sessão com o Google expirou. Tente de novo.", flash[:alert]

    mock_google(uid: "903")
    sign_in_with_google
    travel 16.minutes do
      post google_identity_path, params: { current_password: "password" }
      assert_redirected_to edit_profile_path
      assert_nil @user.reload.google_identity
    end
  end

  test "conta do Google de outra pessoa não troca a conta logada" do
    sign_in_as @user
    mock_google_identity(identities(:maria_google))

    sign_in_with_google

    assert_redirected_to edit_profile_path
    assert_equal "Esta conta do Google já está vinculada a outra conta.", flash[:alert]
    follow_redirect!
    assert_select ".site-user-menu .avatar[aria-label='João Lima']"
  end

  test "conta do Google já vinculada à própria conta só avisa" do
    sign_in_as users(:maria)
    mock_google_identity(identities(:maria_google))

    sign_in_with_google

    assert_redirected_to edit_profile_path
    assert_equal "Esta conta do Google já está vinculada.", flash[:alert]
  end

  test "com outro Google já vinculado não oferece vincular de novo" do
    sign_in_as users(:maria)
    mock_google(uid: "904", email: "maria@example.com")

    sign_in_with_google

    assert_redirected_to edit_profile_path
    assert_equal "Sua conta já está vinculada a outra conta do Google.", flash[:alert]
  end

  test "não vincula conta do Google com o e-mail de outra conta" do
    sign_in_as @user
    mock_google(uid: "906", email: "ana.costa@example.com")

    sign_in_with_google

    assert_redirected_to edit_profile_path
    assert_equal "Esta conta do Google usa o e-mail de outra conta do Trampa Tudo.", flash[:alert]
    assert_nil session[:pending_google_account]
  end

  test "conta criada com o e-mail do Google antes da confirmação não recebe o vínculo" do
    sign_in_as @user
    mock_google(uid: "910", email: "novo-dono@example.com")
    sign_in_with_google
    users(:ana).update_columns(email_address: "novo-dono@example.com")

    post google_identity_path, params: { current_password: "password" }

    assert_equal "Esta conta do Google usa o e-mail de outra conta do Trampa Tudo.", flash[:alert]
    assert_nil @user.reload.google_identity
  end

  test "com o Google vinculado em outra aba, avisa que a conta já tem Google" do
    sign_in_as @user
    mock_google(uid: "907")
    sign_in_with_google
    Identity.create!(user: @user, provider: Identity::GOOGLE, uid: "908")

    post google_identity_path, params: { current_password: "password" }

    assert_equal "Sua conta já está vinculada a outra conta do Google.", flash[:alert]
    assert_equal "908", @user.reload.google_identity.uid
  end

  test "falha no Google com a conta logada volta ao perfil" do
    sign_in_as @user
    mock_google_failure

    sign_in_with_google
    follow_redirect!

    assert_redirected_to edit_profile_path
  end

  test "desvincula quem tem senha" do
    sign_in_as users(:maria)
    get edit_profile_path
    assert_select "form[action='#{google_identity_path}'] button[data-turbo-confirm]", text: /Desvincular/

    delete google_identity_path

    assert_redirected_to edit_profile_path
    assert_equal "Conta do Google desvinculada.", flash[:notice]
    assert_nil users(:maria).reload.google_identity
  end

  test "conta sem senha não desvincula, nem com o pedido forjado" do
    sign_in_as users(:rita)
    get edit_profile_path
    assert_select "form[action='#{google_identity_path}']", count: 0
    assert_select "section", text: /Defina uma senha para poder desvincular/

    delete google_identity_path

    assert_equal "Defina uma senha para poder desvincular.", flash[:alert]
    assert users(:rita).reload.google_identity
  end

  test "exige login" do
    delete google_identity_path
    assert_redirected_to new_session_path
  end

  test "limita a confirmação da senha a 10 tentativas em 15 minutos" do
    sign_in_as @user
    mock_google(uid: "905")
    sign_in_with_google

    with_rate_limit_counting do
      10.times { post google_identity_path, params: { current_password: "errada" } }
      assert_response :unprocessable_content

      travel 10.minutes
      post google_identity_path, params: { current_password: "password" }
      assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
      assert_nil @user.reload.google_identity
    end
  end

  test "o limite da volta do Google com a conta logada leva ao perfil" do
    sign_in_as @user
    mock_google(uid: "909")

    with_rate_limit_counting do
      10.times { sign_in_with_google }
      sign_in_with_google

      assert_redirected_to edit_profile_path
      assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
    end
  end
end
