require "test_helper"

class Admin::JobPostingClosuresControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:carla)
    @job_posting = job_postings(:pedreiro)
  end

  test "encerra a vaga e volta para onde veio" do
    referer = admin_job_postings_url(q: "pedreiro")

    post admin_job_posting_closure_path(@job_posting), headers: { "Referer" => referer }

    assert_redirected_to referer
    assert_response :see_other
    assert_equal "Vaga \"Ajudante de pedreiro\" encerrada.", flash[:notice]
    assert @job_posting.reload.closed_by_admin?
    assert_not @job_posting.open?
    assert_enqueued_email_with JobPostingMailer, :closed_by_admin, args: [ @job_posting ]
    assert_no_enqueued_jobs only: NotifyApplicantsOfClosureJob
  end

  test "encerrar de novo não avisa o dono de novo" do
    @job_posting.close!(by_admin: true)

    post admin_job_posting_closure_path(@job_posting)

    assert_no_enqueued_emails
  end

  test "vaga encerrada pelo dono passa a ser da moderação" do
    job_posting = job_postings(:encerrada)

    post admin_job_posting_closure_path(job_posting)

    assert_redirected_to admin_job_postings_path
    assert job_posting.reload.closed_by_admin?
  end

  test "reabre a vaga encerrada pelo admin" do
    @job_posting.close!(by_admin: true)

    delete admin_job_posting_closure_path(@job_posting), headers: { "Referer" => job_posting_url(@job_posting) }

    assert_redirected_to job_posting_url(@job_posting)
    assert_equal "Vaga \"Ajudante de pedreiro\" reaberta.", flash[:notice]
    assert @job_posting.reload.open?
    assert_not @job_posting.closed_by_admin?
  end

  test "não reabre a vaga encerrada pelo dono" do
    job_posting = job_postings(:encerrada)

    delete admin_job_posting_closure_path(job_posting)

    assert_equal "A vaga não foi encerrada pela moderação.", flash[:alert]
    assert job_posting.reload.closed?
  end
end
