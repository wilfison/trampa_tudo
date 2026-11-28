require "test_helper"

class GoogleRegistrationsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup do
    mock_google(uid: "500", email: "Nova@Gmail.com", name: "Nova Pessoa")
  end

  test "mostra o e-mail do Google, o nome preenchido e os termos, sem senha" do
    sign_in_with_google
    follow_redirect!

    assert_response :success
    assert_select ".form-control-plaintext", text: "nova@gmail.com"
    assert_select "input[name='user[name]'][value='Nova Pessoa']"
    assert_select "select[name='user[locality_id]']"
    assert_select "input[name='user[terms_of_service]']"
    assert_select "input[type=password]", count: 0
  end

  test "cria a conta sem senha, com o e-mail confirmado e o vínculo, e já entra" do
    sign_in_with_google

    assert_difference [ "User.count", "Identity.count" ] do
      assert_no_enqueued_emails { complete_registration }
    end

    user = User.find_by!(email_address: "nova@gmail.com")
    assert_redirected_to root_url
    assert_equal "Conta criada. Olá, Nova Pessoa!", flash[:notice]
    assert_not user.password_set?
    assert user.email_verified?
    assert_in_delta Time.current, user.terms_accepted_at, 5.seconds
    assert_equal "500", user.google_identity.uid
    assert cookies[:session_id].present?
    assert_nil session[:pending_google_account]
  end

  test "e-mail e uid enviados pelo formulário são ignorados" do
    sign_in_with_google
    complete_registration(email_address: "outra@example.com", uid: "999")

    assert User.exists?(email_address: "nova@gmail.com")
    assert_not User.exists?(email_address: "outra@example.com")
    assert Identity.exists?(uid: "500")
  end

  test "sem os termos ou sem localidade mostra os erros e mantém os dados do Google" do
    sign_in_with_google

    assert_no_difference -> { User.count } do
      complete_registration(terms_of_service: "0", locality_id: "")
    end

    assert_response :unprocessable_content
    assert_select "input.is-invalid[name='user[terms_of_service]']"
    assert_select "select.is-invalid[name='user[locality_id]']"

    complete_registration
    assert User.exists?(email_address: "nova@gmail.com")
  end

  test "sem os dados do Google ou depois de 15 minutos manda tentar de novo" do
    get new_google_registration_path
    assert_redirected_to new_session_path
    assert_equal "Sua sessão com o Google expirou. Tente de novo.", flash[:alert]

    sign_in_with_google
    travel 16.minutes do
      assert_no_difference -> { User.count } do
        complete_registration
      end
      assert_redirected_to new_session_path
      assert_equal "Sua sessão com o Google expirou. Tente de novo.", flash[:alert]
    end
  end

  test "conta criada com o mesmo e-mail no meio do caminho manda entrar nela" do
    sign_in_with_google
    users(:joao).update_columns(email_address: "nova@gmail.com")

    assert_no_difference [ "User.count", "Identity.count" ] do
      complete_registration
    end

    assert_redirected_to new_session_path(email_address: "nova@gmail.com")
    assert_equal "Já existe uma conta com este e-mail. Entre com a sua senha para vincular o Google.", flash[:alert]
  end

  test "conta do Google vinculada a outra conta no meio do caminho não cria nada" do
    sign_in_with_google
    Identity.create!(user: users(:joao), provider: Identity::GOOGLE, uid: "500")

    assert_no_difference -> { User.count } do
      complete_registration
    end

    assert_redirected_to new_session_path
    assert_equal "Esta conta do Google já tem conta no Trampa Tudo. Entre com o Google.", flash[:alert]
    assert_nil session[:pending_google_account]
  end

  test "sair do fluxo descarta os dados do Google, mas o prefetch do Turbo não" do
    sign_in_with_google

    get root_path, headers: { "X-Sec-Purpose" => "prefetch" }
    assert session[:pending_google_account].present?

    get terms_path
    get new_session_path
    assert session[:pending_google_account].present?

    get root_path
    assert_nil session[:pending_google_account]

    sign_in_with_google
    get my_job_postings_path
    assert_redirected_to new_session_path
    assert_nil session[:pending_google_account]

    get new_google_registration_path
    assert_redirected_to new_session_path
  end

  test "sair apaga os dados do Google pendentes" do
    sign_in_as users(:joao)
    sign_in_with_google
    delete session_path

    assert_nil session[:pending_google_account]
  end

  test "quem já está logado vai para a home" do
    sign_in_as users(:joao)

    get new_google_registration_path

    assert_redirected_to root_path
  end

  test "conta criada pelo Google sem celular é mandada ao perfil ao publicar vaga" do
    sign_in_with_google
    complete_registration(phone: "")

    get new_job_posting_path

    assert_redirected_to edit_profile_path
    follow_redirect!
    assert_select ".alert", text: /informe seu celular/
  end

  test "o cadastro mostra o botão do Google fora do formulário" do
    get new_registration_path

    assert_select "form[action='#{google_login_path}'] button", text: /Criar conta com Google/
    assert_select "form[action='#{registration_path}'] form", count: 0
  end

  test "limita a conclusão do cadastro a 10 tentativas em 3 minutos" do
    sign_in_with_google

    with_rate_limit_counting do
      10.times { complete_registration(terms_of_service: "0") }
      assert_response :unprocessable_content

      complete_registration
      assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
    end
  end

  private
    def complete_registration(**overrides)
      post google_registration_path, params: { user: {
        name: "Nova Pessoa", locality_id: localities(:pacoval).id, phone: "(93) 99876-5432", terms_of_service: "1"
      }.merge(overrides) }
    end
end
