require "test_helper"

class Admin::JobPostingsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:carla) }

  test "lista as vagas, inclusive as de contas suspensas" do
    get admin_job_postings_path

    assert_response :success
    assert_select ".admin-job-posting", 5
    assert_select ".admin-job-posting", text: /Eletricista para reforma.*Autor suspenso/m
  end

  test "busca e filtra, inclusive encerradas" do
    JobPosting.refresh_search_vectors

    get admin_job_postings_path, params: { q: "criancas" }
    assert_select ".admin-job-posting", 1
    assert_select ".admin-job-posting", text: /Babá para as tardes.*Encerrada/m
    assert_select "body", /1 vaga encontrada/

    get admin_job_postings_path, params: { status: "open", category: "construcao" }
    assert_select ".admin-job-posting", 2
  end

  test "filtra pelo autor e mantém o autor no form" do
    maria = users(:maria)

    get admin_job_postings_path, params: { user_id: maria.id, status: "all" }

    assert_select ".admin-job-posting", 2
    assert_select ".admin-author-filter", /Vagas de Maria Souza/
    assert_select ".admin-author-filter a[href=?]", admin_job_postings_path(status: "all")
    assert_select "form.job-posting-filter input[type=hidden][name=user_id][value=?]", maria.id.to_s
    assert_select "a[href=?]", admin_job_postings_path(user_id: maria.id), text: /Limpar/
  end

  test "oferece encerrar ou reabrir conforme quem encerrou" do
    job_postings(:cozinheira).close_by_admin!(reason: "spam")

    get admin_job_postings_path

    assert_select "form[action=?] button", admin_job_posting_closure_path(job_postings(:pedreiro)), text: /Encerrar/
    assert_select "form[action=?] button", admin_job_posting_closure_path(job_postings(:encerrada)), text: /Encerrar/
    assert_select "form[action=?] button", admin_job_posting_closure_path(job_postings(:cozinheira)), text: /Reabrir/
    assert_select ".admin-job-posting", text: /Cozinheira.*Encerrada pela moderação/m
  end

  test "show mostra o motivo e a observação da moderação" do
    job_posting = job_postings(:cozinheira)
    job_posting.close_by_admin!(reason: "golpe", note: "Pede pix.")

    get admin_job_posting_path(job_posting)

    assert_select ".admin-job-posting-dates", /Golpe ou fraude/
    assert_select ".admin-job-posting-dates", /Pede pix\./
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

  test "show separa a denúncia de conta suspensa, sem ação, como a fila" do
    job_posting = job_postings(:cozinheira)
    users(:maria).suspend!

    get admin_job_posting_path(job_posting)

    assert_select ".admin-job-posting-reports", /De contas suspensas, fora da fila \(1\)/
    assert_select ".admin-job-posting-reports", text: /Pendentes/, count: 0
    assert_select ".admin-job-posting-reports form[action*=?]", "revisao", count: 0
  end
end
