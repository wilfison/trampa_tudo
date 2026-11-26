require "test_helper"

class Admin::ReportReviewsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:carla)
    @job_posting = job_postings(:pedreiro)
    @until_id = Report.maximum(:id)
  end

  test "resolve as pendentes da vaga e volta para a fila" do
    post admin_job_posting_report_review_path(@job_posting, outcome: "resolved", until_id: @until_id),
         headers: { "Referer" => admin_reports_url }

    assert_redirected_to admin_reports_url
    assert_equal "Denúncias da vaga \"Ajudante de pedreiro\" resolvidas.", flash[:notice]
    assert_equal %w[ resolved resolved ], @job_posting.reports.pluck(:status)
    assert reports(:outro_cozinheira).reload.pending?
  end

  test "descarta" do
    post admin_job_posting_report_review_path(@job_posting, outcome: "dismissed", until_id: @until_id)

    assert_equal "Denúncias da vaga \"Ajudante de pedreiro\" descartadas.", flash[:notice]
    assert @job_posting.reports.all?(&:dismissed?)
  end

  test "sem until_id não muda nada" do
    post admin_job_posting_report_review_path(@job_posting, outcome: "resolved")

    assert_equal "Escolha resolver ou descartar.", flash[:alert]
    assert @job_posting.reports.all?(&:pending?)
  end

  test "resultado fora da lista não muda nada" do
    post admin_job_posting_report_review_path(@job_posting, outcome: "pending", until_id: @until_id)

    assert_equal "Escolha resolver ou descartar.", flash[:alert]
    assert @job_posting.reports.all?(&:pending?)
  end
end
