require "test_helper"

class Admin::ReportsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:carla) }

  test "a fila agrupa por vaga, as mais denunciadas primeiro" do
    get admin_reports_path

    assert_response :success
    assert_select "body", /2 vagas denunciadas/
    items = css_select(".admin-report-queue-item")
    assert_equal 2, items.size
    assert_match(/Ajudante de pedreiro.*2 denúncias/m, items.first.text)
    assert_match(/Cozinheira para restaurante.*1 denúncia/m, items[1].text)
    assert_select ".admin-report", 3
    assert_select ".admin-report", text: /Outro motivo.*Maria Souza.*Pede depósito antecipado/m
  end

  test "cada vaga da fila tem as ações de moderação" do
    job_posting = job_postings(:pedreiro)

    get admin_reports_path

    until_id = reports(:spam_pedreiro, :golpe_pedreiro).map(&:id).max
    assert_select "form[action=?]", admin_job_posting_report_review_path(job_posting, outcome: "resolved", until_id:)
    assert_select "form[action=?]", admin_job_posting_report_review_path(job_posting, outcome: "dismissed", until_id:)
    assert_select "form[action=?]", admin_job_posting_closure_path(job_posting)
    assert_select "form[action=?] button", admin_user_suspension_path(job_posting.user), text: /Suspender autor/
    assert_select "[data-form-action=?]", admin_job_posting_path(job_posting)
  end

  test "o modal de encerrar marca o motivo mais denunciado e resolve as denúncias vistas" do
    job_posting = job_postings(:pedreiro)
    reports(:golpe_pedreiro).update!(reason: "spam")

    get admin_reports_path

    until_id = reports(:spam_pedreiro, :golpe_pedreiro).map(&:id).max
    assert_select "#closure-modal-#{job_posting.id}" do
      assert_select "input[name=reason][value=spam][checked]"
      assert_select "label", text: "Spam ou propaganda (2 denúncias)"
      assert_select "input[name=until_id][value=?]", until_id.to_s
      assert_select ".alert", /2 denúncias pendentes serão marcadas como resolvidas/
    end
  end

  test "denúncia de conta suspensa sai da fila e do badge" do
    users(:maria).suspend!

    get admin_reports_path

    assert_select ".admin-report-queue-item", 1
    assert_select "a.admin-sidebar-link[href=?]", admin_reports_path, text: /Denúncias\s*1/
  end

  test "a sidebar mostra o número de vagas pendentes" do
    get admin_job_postings_path

    assert_select "a.admin-sidebar-link[href=?]", admin_reports_path, text: /Denúncias\s*2/
  end

  test "revisadas lista cada denúncia com o resultado" do
    get admin_reports_path(tab: "revisadas")

    assert_select ".admin-reviewed-report", 1
    assert_select ".admin-reviewed-report", text: /Cozinheira para restaurante.*Descartada.*Vaga falsa/m
  end

  test "sem pendentes" do
    Report.update_all(status: "resolved", reviewed_at: Time.current)

    get admin_reports_path

    assert_select "body", /Nenhuma denúncia pendente/
    assert_select "a.admin-sidebar-link[href=?] .badge", admin_reports_path, count: 0
  end
end
