require "test_helper"

class Admin::AuditEventsControllerTest < ActionDispatch::IntegrationTest
  test "quem não é admin recebe 404" do
    get admin_audit_events_path
    assert_response :not_found

    sign_in_as users(:maria)
    get admin_audit_events_path
    assert_response :not_found
  end

  test "lista os registros, dos mais recentes aos mais antigos" do
    sign_in_as users(:carla)

    get admin_audit_events_path

    assert_response :success
    assert_select ".admin-sidebar-link.active", "Auditoria"
    assert_select ".admin-audit-event", count: AuditEvent.count
    assert_select ".admin-audit-event:first-of-type", /Carla Mendes\s+suspendeu a conta\s+Paulo Rocha/
    assert_select ".admin-audit-event a[href='#{admin_job_posting_path(job_postings(:pedreiro))}']", "Ajudante de pedreiro"
  end

  test "alvo apagado mostra o rótulo e os detalhes" do
    sign_in_as users(:carla)

    get admin_audit_events_path(event: "job_posting.remove")

    assert_select ".admin-audit-event", count: 1
    assert_select ".admin-audit-event", /Vaga de golpe \(não existe mais\)/
    assert_select ".admin-audit-event", /Denúncias: 3 · Autor \(id\): 12 · IP 203.0.113.10/
  end

  test "autor excluído aparece como conta excluída" do
    sign_in_as users(:carla)
    AuditEvent.where(id: audit_events(:login_maria).id).update_all(actor_id: nil)

    get admin_audit_events_path(event: "session.create")

    assert_select ".admin-audit-event", /Conta excluída\s+entrou na conta/
  end

  test "filtra pela conta, como autora ou como alvo" do
    sign_in_as users(:carla)

    get admin_audit_events_path(user_id: users(:paulo).id)

    assert_select ".admin-audit-event", count: 1
    assert_select "p", /Só os registros da conta\s+Paulo Rocha/
  end

  test "filtra por período e ignora data inválida" do
    sign_in_as users(:carla)

    get admin_audit_events_path(from: 36.hours.ago.to_date.iso8601, to: "ontem")
    assert_select ".admin-audit-event", count: AuditEvent.where(created_at: 36.hours.ago.beginning_of_day..).count

    get admin_audit_events_path(to: 4.days.ago.to_date.iso8601)
    assert_select ".admin-audit-event", count: 1

    get admin_audit_events_path(from: "2" * 200, to: "999999999-01-01")
    assert_select ".admin-audit-event", count: AuditEvent.count
  end

  test "a tela da vaga mostra o histórico da moderação" do
    sign_in_as users(:carla)

    get admin_job_posting_path(job_postings(:pedreiro))

    assert_select ".admin-job-posting-history li", count: 2
    assert_select ".admin-job-posting-history li:first-of-type", /Carla Mendes\s+reabriu a vaga/
  end

  test "a lista de usuários leva ao histórico da conta" do
    sign_in_as users(:carla)

    get admin_users_path

    assert_select "a[href=?]", admin_audit_events_path(user_id: users(:maria).id), "Histórico"
  end
end
