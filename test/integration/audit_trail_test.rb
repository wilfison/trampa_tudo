require "test_helper"

# Cada ação auditada grava um AuditEvent; as que não têm efeito, não.
class AuditTrailTest < ActionDispatch::IntegrationTest
  setup { @admin = users(:carla) }

  test "suspender e reativar a conta" do
    sign_in_as @admin

    post admin_user_suspension_path(users(:maria))
    assert_event "user.suspend", actor: @admin, subject: users(:maria), label: "Maria Souza"

    delete admin_user_suspension_path(users(:maria))
    assert_event "user.reactivate", actor: @admin, subject: users(:maria)
  end

  test "reativar conta que não está suspensa e suspender admin não gravam" do
    sign_in_as @admin
    users(:joao).update_columns(admin: true)

    assert_no_difference -> { AuditEvent.count } do
      delete admin_user_suspension_path(users(:maria))
      post admin_user_suspension_path(users(:joao))
    end
  end

  test "encerrar e reabrir a vaga pela moderação" do
    sign_in_as @admin
    job_posting = job_postings(:cozinheira)

    post admin_job_posting_closure_path(job_posting), params: { reason: "falsa" }
    event = assert_event "job_posting.close_by_admin", actor: @admin, subject: job_posting, label: job_posting.title
    assert_equal({ "reason" => "Vaga falsa ou já preenchida" }, event.metadata)

    assert_no_difference -> { AuditEvent.count } do
      post admin_job_posting_closure_path(job_posting), params: { reason: "falsa" }
    end

    delete admin_job_posting_closure_path(job_posting)
    assert_event "job_posting.reopen_by_admin", actor: @admin, subject: job_posting
  end

  test "remover a vaga guarda o autor e as denúncias" do
    sign_in_as @admin
    job_posting = job_postings(:pedreiro)

    delete admin_job_posting_path(job_posting)

    event = assert_event "job_posting.remove", actor: @admin, label: "Ajudante de pedreiro"
    assert_equal [ "JobPosting", job_posting.id ], [ event.subject_type, event.subject_id ]
    assert_equal({ "author_id" => users(:maria).id, "reports" => 2 }, event.metadata)
  end

  test "revisar as denúncias" do
    sign_in_as @admin
    job_posting = job_postings(:pedreiro)
    until_id = job_posting.reports.maximum(:id)

    post admin_job_posting_report_review_path(job_posting, outcome: "resolved", until_id:)
    event = assert_event "reports.resolve", actor: @admin, subject: job_posting
    assert_equal({ "count" => 2 }, event.metadata)

    assert_no_difference -> { AuditEvent.count } do
      post admin_job_posting_report_review_path(job_posting, outcome: "dismissed", until_id:)
    end
  end

  test "criar, editar e remover categoria" do
    sign_in_as @admin

    post admin_categories_path, params: { category: { name: "Limpeza", slug: "limpeza", position: 9 } }
    category = Category.find_by!(slug: "limpeza")
    assert_event "category.create", actor: @admin, subject: category, label: "Limpeza"

    patch admin_category_path(category), params: { category: { name: "Limpeza e faxina", slug: "limpeza", position: 9 } }
    event = assert_event "category.update", actor: @admin, subject: category, label: "Limpeza e faxina"
    assert_equal({ "name" => [ "Limpeza", "Limpeza e faxina" ] }, event.metadata)

    delete admin_category_path(category)
    assert_event "category.destroy", actor: @admin, label: "Limpeza e faxina"
  end

  test "categoria inválida, sem mudança ou com vaga não grava" do
    sign_in_as @admin
    category = categories(:construcao)

    assert_no_difference -> { AuditEvent.count } do
      post admin_categories_path, params: { category: { name: "", slug: "", position: 1 } }
      patch admin_category_path(category),
            params: { category: { name: category.name, slug: category.slug, position: category.position } }
      delete admin_category_path(category)
    end
  end

  test "login grava; senha errada e conta suspensa não" do
    assert_no_difference -> { AuditEvent.count } do
      post session_path, params: { email_address: "maria@example.com", password: "errada" }
      post session_path, params: { email_address: users(:paulo).email_address, password: "password" }
    end

    post session_path, params: { email_address: "maria@example.com", password: "password" }
    assert_event "session.create", actor: users(:maria), subject: users(:maria)
  end

  test "redefinir a senha" do
    user = users(:maria)

    assert_no_difference -> { AuditEvent.count } do
      put password_path(user.password_reset_token), params: { password: "curta", password_confirmation: "curta" }
    end

    put password_path(user.password_reset_token), params: { password: "nova-senha-1", password_confirmation: "nova-senha-1" }
    assert_event "password.reset", actor: user, subject: user
  end

  test "trocar o e-mail guarda o anterior e o novo" do
    user = users(:maria)
    sign_in_as user

    assert_no_difference -> { AuditEvent.count } do
      patch profile_path, params: { user: { name: "Maria S." } }
      patch profile_path, params: { user: { email_address: "outra@example.com", current_password: "errada" } }
    end

    patch profile_path, params: { user: { email_address: "maria.nova@example.com", current_password: "password" } }
    event = assert_event "account.email_change", actor: user, subject: user
    assert_equal({ "from" => "maria@example.com", "to" => "maria.nova@example.com" }, event.metadata)
  end

  test "excluir a conta deixa o evento sem autor, nome nem IP, e apaga os de conta" do
    user = users(:maria)
    login_id = audit_events(:login_maria).id
    sign_in_as user

    delete profile_path, params: { current_password: "password" }

    event = AuditEvent.recent.first
    assert_equal [ "account.destroy", "User", user.id ], [ event.action, event.subject_type, event.subject_id ]
    assert_nil event.actor_id
    assert_nil event.subject_label
    assert_nil event.ip_address
    assert_not AuditEvent.exists?(login_id)
    assert_empty event.metadata
  end

  test "excluir a conta com vaga encerrada pela moderação guarda a contagem" do
    job_postings(:pedreiro).close_by_admin!(reason: "spam")
    sign_in_as users(:maria)

    delete profile_path, params: { current_password: "password" }

    assert_equal({ "moderated_job_postings" => 1, "reports" => 2 }, AuditEvent.recent.first.metadata)
  end

  test "suspender conta já suspensa não grava nem troca a data" do
    sign_in_as @admin

    assert_no_changes -> { [ AuditEvent.count, users(:paulo).reload.suspended_at ] } do
      post admin_user_suspension_path(users(:paulo))
    end
  end

  test "o cadastro grava o primeiro acesso" do
    post registration_path, params: { user: { name: "Nova Pessoa", email_address: "nova@example.com",
                                              password: "senha-segura-1", password_confirmation: "senha-segura-1",
                                              locality_id: localities(:sede).id, terms_of_service: "1" } }

    user = User.find_by!(email_address: "nova@example.com")
    assert_event "session.create", actor: user, subject: user
  end

  test "vincular o Google pelo login" do
    user = users(:joao)
    mock_google(uid: "800", email: user.email_address)
    sign_in_with_google

    post session_path, params: { email_address: user.email_address, password: "password" }

    event = AuditEvent.find_by!(action: "identity.link")
    assert_equal [ user, user, "127.0.0.1" ], [ event.actor, event.subject, event.ip_address ]
  end

  test "vincular e desvincular o Google pelo perfil" do
    user = users(:joao)
    sign_in_as user
    mock_google(uid: "801")
    sign_in_with_google

    post google_identity_path, params: { current_password: "password" }
    assert_event "identity.link", actor: user, subject: user

    delete google_identity_path
    assert_event "identity.unlink", actor: user, subject: user
  end

  private
    def assert_event(action, actor:, subject: nil, label: nil)
      event = AuditEvent.order(:id).last
      assert_equal action, event.action
      assert_equal actor, event.actor
      assert_equal "127.0.0.1", event.ip_address
      assert_equal subject, event.subject if subject
      assert_equal label, event.subject_label if label
      event
    end
end
