require "test_helper"

class JobApplicationContactsControllerTest < ActionDispatch::IntegrationTest
  setup { @job_application = job_applications(:joao_pedreiro) }

  test "o dono liga para o candidato e a tentativa é registrada" do
    sign_in_as users(:maria)

    freeze_time do
      post contact_job_application_path(@job_application, channel: "phone")

      assert_redirected_to "tel:+5593993456789"
      assert_response :see_other
      @job_application.reload
      assert_equal 1, @job_application.contact_attempts_count
      assert_equal Time.current, @job_application.last_contact_attempt_at
    end
  end

  test "o dono abre o WhatsApp do candidato" do
    sign_in_as users(:maria)

    post contact_job_application_path(@job_application, channel: "whatsapp")

    assert_redirected_to "https://wa.me/5593993456789"
    assert_equal 1, @job_application.reload.contact_attempts_count
  end

  test "contata candidato de vaga encerrada" do
    job_postings(:pedreiro).close!
    sign_in_as users(:maria)

    post contact_job_application_path(@job_application, channel: "phone")

    assert_redirected_to "tel:+5593993456789"
  end

  test "não contata candidato de vaga encerrada pela moderação" do
    job_postings(:pedreiro).close_by_admin!(reason: "spam")
    sign_in_as users(:maria)

    post contact_job_application_path(@job_application, channel: "whatsapp")

    assert_redirected_to job_posting_path(job_postings(:pedreiro))
    assert_equal "A vaga foi encerrada pela moderação: o contato com os candidatos não está disponível.", flash[:alert]
    assert_equal 0, @job_application.reload.contact_attempts_count
  end

  test "sem login vai para o login e volta para a vaga" do
    post contact_job_application_path(@job_application, channel: "phone")

    assert_redirected_to new_session_path
    assert_equal 0, @job_application.reload.contact_attempts_count

    post session_path, params: { email_address: "maria@example.com", password: "password" }
    assert_redirected_to job_posting_url(@job_application.job_posting)
  end

  test "sem login, candidatura inexistente volta para minhas vagas" do
    post contact_job_application_path(id: 0, channel: "phone")

    post session_path, params: { email_address: "maria@example.com", password: "password" }
    assert_redirected_to my_job_postings_url
  end

  test "quem não é o dono da vaga recebe 404" do
    sign_in_as users(:ana)

    post contact_job_application_path(@job_application, channel: "phone")

    assert_response :not_found
    assert_equal 0, @job_application.reload.contact_attempts_count
  end

  test "candidato suspenso não é contatado" do
    @job_application.user.suspend!
    sign_in_as users(:maria)

    post contact_job_application_path(@job_application, channel: "phone")

    assert_response :not_found
  end

  test "canal inválido dá 400 e não registra" do
    sign_in_as users(:maria)

    post contact_job_application_path(@job_application, channel: "https://exemplo.com")

    assert_response :bad_request
    assert_equal 0, @job_application.reload.contact_attempts_count
  end

  test "candidato sem celular volta para a vaga" do
    @job_application.user.update_columns(phone: nil)
    sign_in_as users(:maria)

    post contact_job_application_path(@job_application, channel: "phone")

    assert_redirected_to job_posting_path(@job_application.job_posting)
    assert_equal "Este candidato não tem celular cadastrado.", flash[:alert]
    assert_equal 0, @job_application.reload.contact_attempts_count
  end

  test "pedido recusado não gasta o limite" do
    @job_application.user.update_columns(phone: nil)
    sign_in_as users(:maria)

    with_rate_limit_counting do
      30.times { post contact_job_application_path(@job_application, channel: "sms") }
      30.times { post contact_job_application_path(@job_application, channel: "phone") }
      @job_application.user.update_columns(phone: "+5593993456789")
      post contact_job_application_path(@job_application, channel: "phone")
    end

    assert_redirected_to "tel:+5593993456789"
  end

  test "limita a 30 contatos por hora" do
    sign_in_as users(:maria)

    with_rate_limit_counting do
      30.times { post contact_job_application_path(@job_application, channel: "phone") }
      post contact_job_application_path(@job_application, channel: "whatsapp")
    end

    assert_redirected_to job_posting_path(@job_application.job_posting)
    assert_equal "Muitos contatos em pouco tempo. Tente de novo mais tarde.", flash[:alert]
    assert_equal 30, @job_application.reload.contact_attempts_count
  end
end
