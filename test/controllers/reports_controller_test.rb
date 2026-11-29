require "test_helper"

class ReportsControllerTest < ActionDispatch::IntegrationTest
  setup { @job_posting = job_postings(:eletricista).tap { it.user.reactivate! } }

  test "o form exige login e volta para ele depois de entrar" do
    get new_job_posting_report_path(@job_posting)
    assert_redirected_to new_session_path

    post session_path, params: { email_address: users(:joao).email_address, password: "password" }
    assert_redirected_to new_job_posting_report_url(@job_posting)
  end

  test "e-mail não confirmado vai para a confirmação" do
    sign_in_as users(:lucas)

    get new_job_posting_report_path(@job_posting)

    assert_redirected_to email_verification_path
    assert_equal "Confirme seu e-mail para denunciar.", flash[:alert]
    assert_equal new_job_posting_report_url(@job_posting), session[:return_to_after_completing_profile]
  end

  test "admin não denuncia" do
    sign_in_as users(:carla)

    assert_no_difference -> { Report.count } do
      post job_posting_report_path(@job_posting), params: { report: { reason: "spam" } }
    end

    assert_redirected_to job_posting_path(@job_posting)
    assert_equal "Admin modera pela fila de denúncias.", flash[:alert]
  end

  test "mostra o form com os motivos" do
    sign_in_as users(:joao)

    get new_job_posting_report_path(@job_posting)

    assert_response :success
    assert_select "input[type=radio][name='report[reason]']", Report.reasons.size
    assert_select "textarea[name='report[details]']"
  end

  test "denuncia e volta para a vaga" do
    sign_in_as users(:joao)

    assert_difference -> { Report.count } do
      post job_posting_report_path(@job_posting), params: { report: { reason: "ofensivo", details: " Xingamento. " } }
    end

    assert_redirected_to job_posting_path(@job_posting)
    assert_equal "Denúncia enviada. A moderação vai analisar.", flash[:notice]
    report = Report.last
    assert_equal [ users(:joao), "ofensivo", "Xingamento.", "pending" ],
                 [ report.user, report.reason, report.details, report.status ]
  end

  test "outro motivo sem detalhe volta o form com erro" do
    sign_in_as users(:joao)

    assert_no_difference -> { Report.count } do
      post job_posting_report_path(@job_posting), params: { report: { reason: "outro", details: "" } }
    end

    assert_response :unprocessable_content
    assert_select "textarea.is-invalid"
  end

  test "o dono e quem já denunciou voltam para a vaga" do
    sign_in_as users(:maria)
    get new_job_posting_report_path(job_postings(:pedreiro))
    assert_redirected_to job_posting_path(job_postings(:pedreiro))
    assert_equal "Você não pode denunciar a própria vaga.", flash[:alert]

    sign_in_as users(:joao)
    assert_no_difference -> { Report.count } do
      post job_posting_report_path(job_postings(:pedreiro)), params: { report: { reason: "spam" } }
    end
    assert_equal "Você já denunciou esta vaga.", flash[:notice]
  end

  test "vaga escondida dá 404" do
    job_postings(:cozinheira).close_by_admin!(reason: "spam")
    sign_in_as users(:ana)

    get new_job_posting_report_path(job_postings(:cozinheira))

    assert_response :not_found
  end

  test "limita a 10 denúncias por hora" do
    sign_in_as users(:joao)

    with_rate_limit_counting do
      10.times { post job_posting_report_path(@job_posting), params: { report: { reason: "outro" } } }
      post job_posting_report_path(@job_posting), params: { report: { reason: "spam" } }
    end

    assert_redirected_to job_posting_path(@job_posting)
    assert_equal "Muitas denúncias em pouco tempo. Tente de novo mais tarde.", flash[:alert]
    assert_not Report.exists?(job_posting: @job_posting, user: users(:joao))
  end
end
