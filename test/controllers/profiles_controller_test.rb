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

  test "excluir a conta exige login" do
    assert_no_difference -> { User.count } do
      delete profile_path, params: { current_password: "password" }
    end

    assert_redirected_to new_session_path
  end

  test "exclui a conta com a senha atual, junto com as vagas e as candidaturas recebidas" do
    sign_in_as @user
    # Maria tem duas vagas (pedreiro e encerrada): o Bullet só acusa N+1 na cascata com 2 ou mais.
    posting_ids = @user.job_postings.ids

    assert_difference -> { User.count } => -1, -> { JobPosting.count } => -2, -> { JobApplication.count } => -2 do
      delete profile_path, params: { current_password: "password" }
    end

    assert_redirected_to root_path
    assert_response :see_other
    assert_equal "Sua conta foi excluída.", flash[:notice]
    assert_not User.exists?(@user.id)
    assert_not JobPosting.exists?(id: posting_ids)
    assert_not Session.exists?(user_id: @user.id)
    assert cookies[:session_id].blank?
  end

  test "excluir a conta apaga as candidaturas da pessoa e atualiza o contador da vaga" do
    joao = users(:joao)
    sign_in_as joao
    # Segunda candidatura, para o Bullet enxergar N+1 na cascata.
    JobApplication.create!(job_posting: job_postings(:eletricista), user: joao)

    assert_difference -> { job_postings(:pedreiro).reload.job_applications_count } => -1,
                      -> { job_postings(:eletricista).reload.job_applications_count } => -1 do
      delete profile_path, params: { current_password: "password" }
    end

    assert_not JobApplication.exists?(user_id: joao.id)
    assert_not JobPosting.exists?(user_id: joao.id)
  end

  test "com a senha errada não exclui a conta" do
    sign_in_as @user

    assert_no_difference -> { User.count } do
      delete profile_path, params: { current_password: "errada" }
    end

    assert_redirected_to edit_profile_path
    assert_equal "Senha atual está incorreta. A conta não foi excluída.", flash[:alert]
    get edit_profile_path
    assert_response :success
  end

  test "conta sem senha vê o aviso, o e-mail só para leitura e nenhum campo de senha" do
    sign_in_as users(:rita)

    get edit_profile_path

    assert_select ".alert-warning", text: /Sua conta não tem senha/
    assert_select "form[action='#{passwords_path}'] button", text: /Definir senha/
    assert_select "input[type=email][readonly]:not([name])"
    assert_select "input[type=password]", count: 0
    assert_select "section", text: /Defina uma senha para excluir a conta/
    assert_select "form[action='#{profile_path}'] input[name=_method][value=delete]", count: 0
  end

  test "conta sem senha edita o resto do perfil, mas não troca o e-mail" do
    user = users(:rita)
    sign_in_as user

    patch profile_path, params: { user: { name: "Rita A.", phone: "(93) 99111-2222", email_address: "nova@example.com" } }

    assert_response :unprocessable_content
    assert_select ".alert-danger", text: /Defina uma senha para trocar o e-mail/
    assert_select "input[type=email][readonly][value='rita@gmail.com']"
    assert_equal "rita@gmail.com", user.reload.email_address

    patch profile_path, params: { user: { name: "Rita A.", phone: "(93) 99111-2222" } }
    assert_redirected_to edit_profile_path
    assert_equal [ "Rita A.", "+5593991112222" ], user.reload.values_at(:name, :phone)
  end

  test "conta sem senha não é excluída" do
    sign_in_as users(:rita)

    assert_no_difference -> { User.count } do
      delete profile_path, params: { current_password: "" }
    end

    assert_redirected_to edit_profile_path
    assert_equal "Defina uma senha para excluir a conta.", flash[:alert]
  end

  test "depois de definir a senha, a conta troca o e-mail, desvincula e é excluída" do
    user = users(:rita)
    put password_path(user.password_reset_token), params: { password: "nova-senha", password_confirmation: "nova-senha" }
    sign_in_as user

    get edit_profile_path
    assert_select ".alert-warning", count: 0
    assert_select "input[type=email][name='user[email_address]']:not([readonly])"
    assert_select "form[action='#{google_identity_path}'] button", text: /Desvincular/
    assert_select "form[action='#{profile_path}'] input[name=_method][value=delete]", 1

    patch profile_path, params: { user: { email_address: "rita.nova@example.com", current_password: "nova-senha" } }
    assert_equal "rita.nova@example.com", user.reload.email_address

    delete google_identity_path
    assert_nil user.reload.google_identity

    assert_difference -> { User.count }, -1 do
      delete profile_path, params: { current_password: "nova-senha" }
    end
  end

  test "trocar o e-mail com o Google vinculado mantém o vínculo e pede a confirmação" do
    user = users(:maria)
    sign_in_as user

    patch profile_path, params: { user: { email_address: "maria.nova@example.com", current_password: "password" } }

    assert_redirected_to email_verification_path
    assert_not user.reload.email_verified?
    assert user.google_identity
  end

  test "edit mostra o form de exclusão fora do form do perfil" do
    sign_in_as @user

    get edit_profile_path

    assert_select "form[action='#{profile_path}'] input[name=_method][value=delete]", 1
    assert_select "form form", 0
    assert_select "input[type=password][name=current_password][required]"
  end

  test "editar o perfil muitas vezes não trava a exclusão da conta" do
    sign_in_as @user

    with_rate_limit_counting do
      10.times { patch profile_path, params: { user: { bio: "Faço bolos." } } }
      delete profile_path, params: { current_password: "password" }
    end

    assert_redirected_to root_path
    assert_not User.exists?(@user.id)
  end

  test "limita a exclusão a 10 tentativas em 3 minutos" do
    sign_in_as @user

    with_rate_limit_counting do
      11.times { delete profile_path, params: { current_password: "errada" } }
    end

    assert_redirected_to edit_profile_path
    assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
  end
end
