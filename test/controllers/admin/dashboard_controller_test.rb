require "test_helper"

class Admin::DashboardControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:carla) }

  test "mostra os números com link para as listas" do
    get admin_root_path

    assert_response :success
    assert_select ".stat", text: /Abertas\s*3/
    assert_select "a.stat[href=?]", admin_job_postings_path(status: "open")
    assert_select ".stat", text: /Contas suspensas\s*1/
    assert_select "a.stat[href=?]", admin_users_path(state: "suspended")
    assert_select ".stat", text: /Candidaturas\s*2\s*2 nos últimos 7 dias · 2 em 30/
  end

  test "mostra as pendências, com link para a fila de denúncias" do
    get admin_root_path

    assert_select ".admin-pendings a[href=?]", admin_reports_path, text: /2 vagas denunciadas aguardam/
    assert_select ".admin-pendings", /1 conta ativa ainda não confirmou/
  end

  test "sem pendências, não mostra a seção" do
    Report.update_all(status: "resolved", reviewed_at: Time.current)
    User.update_all(email_verified_at: Time.current)

    get admin_root_path

    assert_select ".admin-pendings", count: 0
  end

  test "lista as vagas e as contas mais recentes, com link para o admin" do
    get admin_root_path

    assert_select ".admin-recent-job-postings .list-group-item", Admin::Dashboard::RECENT_LIMIT
    assert_select ".admin-recent-job-postings a[href=?]", admin_job_posting_path(job_postings(:eletricista)),
                  text: "Eletricista para reforma"
    assert_select ".admin-recent-users .list-group-item", Admin::Dashboard::RECENT_LIMIT
    assert_select ".admin-recent-users .list-group-item", text: /Lucas Dias.*E-mail não confirmado/m
  end
end
