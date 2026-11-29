require "test_helper"

class JobApplicationsControllerTest < ActionDispatch::IntegrationTest
  setup { @job_posting = job_postings(:cozinheira) }

  test "sem login vai para o login e volta para a vaga" do
    post job_posting_job_application_path(@job_posting)
    assert_redirected_to new_session_path

    post session_path, params: { email_address: "maria@example.com", password: "password" }
    assert_redirected_to job_posting_url(@job_posting)
  end

  test "candidata o usuário logado" do
    create_push_subscription(@job_posting.user)
    sign_in_as users(:maria)

    assert_difference -> { @job_posting.job_applications.count }, 1 do
      post job_posting_job_application_path(@job_posting)
    end

    assert_redirected_to job_posting_path(@job_posting)
    assert_response :see_other
    assert_equal "Candidatura enviada.", flash[:notice]
    assert_equal 1, @job_posting.reload.job_applications_count
    assert_enqueued_email_with JobPostingMailer, :new_application, args: [ @job_posting.job_applications.last ]
    assert_enqueued_with job: PushNotificationJob, args: [ "Notification::NewApplication", @job_posting.job_applications.last ]
    assert flash[:push_invite]
  end

  test "não candidata duas vezes" do
    sign_in_as users(:joao)

    assert_no_difference -> { JobApplication.count } do
      post job_posting_job_application_path(job_postings(:pedreiro))
    end

    assert_equal "Você já se candidatou a esta vaga.", flash[:alert]
    assert_no_enqueued_emails
  end

  test "o dono não se candidata" do
    sign_in_as users(:joao)

    assert_no_difference -> { JobApplication.count } do
      post job_posting_job_application_path(@job_posting)
    end

    assert_equal "Você não pode se candidatar à própria vaga.", flash[:alert]
  end

  test "retira a candidatura" do
    sign_in_as users(:joao)
    job_posting = job_postings(:pedreiro)

    assert_difference -> { job_posting.job_applications.count }, -1 do
      delete job_posting_job_application_path(job_posting)
    end

    assert_redirected_to job_posting_path(job_posting)
    assert_response :see_other
    assert_equal 1, job_posting.reload.job_applications_count
  end

  test "retirar sem candidatura só volta para a vaga" do
    sign_in_as users(:maria)

    assert_no_difference -> { JobApplication.count } do
      delete job_posting_job_application_path(@job_posting)
    end

    assert_redirected_to job_posting_path(@job_posting)
  end

  test "limita a 20 candidaturas por hora" do
    sign_in_as users(:maria)

    with_rate_limit_counting do
      20.times { post job_posting_job_application_path(@job_posting) }
      # Retirar não conta no limite; a candidatura seguinte já passa dele.
      delete job_posting_job_application_path(@job_posting)
      assert_no_difference -> { JobApplication.count } do
        post job_posting_job_application_path(@job_posting)
      end
    end

    assert_redirected_to job_posting_path(@job_posting)
    assert_response :see_other
    assert_equal "Muitas candidaturas em pouco tempo. Tente de novo mais tarde.", flash[:alert]
  end

  test "não candidata a vaga de conta suspensa" do
    sign_in_as users(:maria)

    assert_no_difference -> { JobApplication.count } do
      post job_posting_job_application_path(job_postings(:eletricista))
    end

    assert_response :not_found
  end

  test "retira a candidatura de vaga escondida pela suspensão do autor" do
    job_posting = job_postings(:eletricista)
    job_posting.job_applications.create!(user: users(:maria))
    sign_in_as users(:maria)

    assert_difference -> { job_posting.job_applications.count }, -1 do
      delete job_posting_job_application_path(job_posting)
    end

    assert_redirected_to root_path
  end

  test "não candidata a vaga encerrada" do
    sign_in_as users(:ana)
    job_posting = job_postings(:encerrada)

    assert_no_difference -> { JobApplication.count } do
      post job_posting_job_application_path(job_posting)
    end

    assert_redirected_to job_posting_path(job_posting)
    assert_equal "Esta vaga não recebe mais candidaturas.", flash[:alert]
  end

  test "retira a candidatura de vaga encerrada" do
    job_postings(:pedreiro).close!
    sign_in_as users(:joao)

    assert_difference -> { JobApplication.count }, -1 do
      delete job_posting_job_application_path(job_postings(:pedreiro))
    end
  end
end
