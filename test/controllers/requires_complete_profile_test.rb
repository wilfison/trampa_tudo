require "test_helper"

class RequiresCompleteProfileTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:lucas)
    @job_posting = job_postings(:pedreiro)
  end

  test "publicar vaga sem e-mail confirmado leva à confirmação" do
    sign_in_as @user

    get new_job_posting_path

    assert_redirected_to email_verification_path
    assert_response :see_other
    assert_equal "Para publicar vagas e se candidatar, confirme seu e-mail e informe seu celular.", flash[:alert]
  end

  test "não cria vaga nem candidatura com o perfil incompleto" do
    sign_in_as @user

    assert_no_difference -> { JobPosting.count } do
      post job_postings_path, params: { job_posting: { title: "Vaga", description: "Descrição",
                                                       locality_id: localities(:sede).id,
                                                       employment_type: "bico", work_mode: "presencial" } }
    end
    assert_redirected_to email_verification_path

    assert_no_difference -> { JobApplication.count } do
      post job_posting_job_application_path(@job_posting)
    end
    assert_redirected_to email_verification_path
  end

  test "sem celular leva ao perfil" do
    @user.update_columns(email_verified_at: Time.current)
    sign_in_as @user

    post job_posting_job_application_path(@job_posting)

    assert_redirected_to edit_profile_path
    assert_equal "Para publicar vagas e se candidatar, informe seu celular.", flash[:alert]
  end

  test "confirma o e-mail, informa o celular e volta para a vaga" do
    sign_in_as @user
    post job_posting_job_application_path(@job_posting)

    post email_verification_path, params: { code: @user.generate_email_verification_code! }
    assert_redirected_to edit_profile_path
    assert_equal "E-mail confirmado.", flash[:notice]

    patch profile_path, params: { user: { phone: "(93) 99111-2222" } }
    assert_redirected_to job_posting_url(@job_posting)

    patch profile_path, params: { user: { name: "Lucas D." } }
    assert_redirected_to edit_profile_path
  end

  test "salvar o perfil ainda sem celular continua no perfil" do
    @user.update_columns(email_verified_at: Time.current)
    sign_in_as @user
    get new_job_posting_path

    patch profile_path, params: { user: { name: "Lucas D.", phone: "" } }

    assert_redirected_to edit_profile_path
    patch profile_path, params: { user: { phone: "(93) 99111-2222" } }
    assert_redirected_to new_job_posting_url
  end

  test "retirar a candidatura não exige perfil completo" do
    @job_posting.job_applications.create!(user: @user)
    sign_in_as @user

    assert_difference -> { JobApplication.count }, -1 do
      delete job_posting_job_application_path(@job_posting)
    end
  end

  test "ver vagas não exige perfil completo" do
    sign_in_as @user

    get job_posting_path(@job_posting)

    assert_response :success
  end

  test "o alerta leva ao próximo passo" do
    sign_in_as @user
    get root_path
    assert_select ".site-complete-profile", /confirme seu e-mail e informe seu celular/
    assert_select ".site-complete-profile a[href='#{email_verification_path}']"

    @user.update_columns(email_verified_at: Time.current)
    get root_path
    assert_select ".site-complete-profile a[href='#{edit_profile_path}']"

    get edit_profile_path
    assert_select ".site-complete-profile", count: 0
  end

  test "no perfil, o alerta aparece enquanto o e-mail não foi confirmado" do
    sign_in_as @user

    get edit_profile_path

    assert_select ".site-complete-profile a[href='#{email_verification_path}']"
  end

  test "candidatura a vaga inexistente dá 404 antes do gate" do
    sign_in_as @user

    post job_posting_job_application_path(job_posting_id: 0)

    assert_response :not_found
  end

  test "com o e-mail já confirmado no meio do fluxo, a confirmação leva ao celular" do
    sign_in_as @user
    get new_job_posting_path
    @user.update_columns(email_verified_at: Time.current)

    get email_verification_path

    assert_redirected_to edit_profile_path
  end

  test "fluxo abandonado não desvia quem completou o perfil por fora" do
    sign_in_as @user
    post job_posting_job_application_path(@job_posting)
    @user.update_columns(email_verified_at: Time.current, phone: "+5593991112222")

    patch profile_path, params: { user: { bio: "Pedreiro." } }

    assert_redirected_to edit_profile_path
  end

  test "sair da conta esquece a página de retorno" do
    sign_in_as @user
    post job_posting_job_application_path(@job_posting)
    delete session_path

    post session_path, params: { email_address: "maria@example.com", password: "password" }
    patch profile_path, params: { user: { bio: "Cozinheira." } }

    assert_redirected_to edit_profile_path
  end

  test "perfil completo não vê o alerta" do
    sign_in_as users(:maria)

    get root_path

    assert_select ".site-complete-profile", count: 0
  end
end
