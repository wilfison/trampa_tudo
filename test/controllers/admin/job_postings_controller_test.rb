require "test_helper"

class Admin::JobPostingsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:carla) }

  test "lista as vagas, inclusive as de contas suspensas" do
    get admin_job_postings_path

    assert_response :success
    assert_select ".admin-job-posting", 5
    assert_select ".admin-job-posting", text: /Eletricista para reforma.*Autor suspenso/m
  end

  test "remove a vaga de qualquer usuário" do
    job_posting = job_postings(:pedreiro)

    assert_difference -> { JobPosting.count } => -1, -> { JobApplication.count } => -2 do
      delete admin_job_posting_path(job_posting)
    end

    assert_redirected_to admin_job_postings_path
    assert_response :see_other
    assert_equal "Vaga \"Ajudante de pedreiro\" removida.", flash[:notice]
  end
end
