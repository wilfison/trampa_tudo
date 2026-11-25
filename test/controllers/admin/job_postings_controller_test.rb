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

  test "pagina de 20 em 20 com o total no subtítulo" do
    create_job_postings(16)

    get admin_job_postings_path
    assert_select ".admin-job-posting", 20
    assert_select "body", /21 vagas, das mais recentes/

    get admin_job_postings_path(page: 2)
    assert_select ".admin-job-posting", 1
  end

  test "remover volta para a página de onde veio" do
    create_job_postings(16)
    referer = admin_job_postings_url(page: 2)

    delete admin_job_posting_path(job_postings(:pedreiro)), headers: { "Referer" => referer }

    assert_redirected_to referer
  end

  test "se a página esvaziou ao remover, vai para a última" do
    create_job_postings(16)
    last_on_page_2 = JobPosting.recent.offset(20).sole
    delete admin_job_posting_path(last_on_page_2), headers: { "Referer" => admin_job_postings_url(page: 2) }

    follow_redirect!

    assert_redirected_to admin_job_postings_path(page: 1)
  end

  test "vagas com a mesma data não se repetem entre as páginas" do
    create_job_postings(25, created_at: Time.current)

    titles = [ 1, 2 ].flat_map do |page|
      get admin_job_postings_path(page:)
      css_select(".admin-job-posting").map(&:text)
    end

    assert_equal 30, titles.uniq.size
  end
end
