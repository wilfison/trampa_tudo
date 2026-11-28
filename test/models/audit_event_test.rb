require "test_helper"

class AuditEventTest < ActiveSupport::TestCase
  setup do
    Current.session = users(:carla).sessions.create!
    Current.ip_address = "203.0.113.99"
  end

  test "record grava autor, alvo, rótulo, IP e detalhes" do
    AuditEvent.record("user.suspend", subject: users(:maria), reason: "teste")
    event = AuditEvent.order(:id).last

    assert_equal users(:carla), event.actor
    assert_equal users(:maria), event.subject
    assert_equal "Maria Souza", event.subject_label
    assert_equal "203.0.113.99", event.ip_address
    assert_equal({ "reason" => "teste" }, event.metadata)
    assert_equal "Suspendeu a conta", event.action_label
  end

  test "record com bloco devolve o resultado do bloco" do
    assert_equal :feito, AuditEvent.record("user.suspend", subject: users(:maria)) { :feito }
  end

  test "bloco que devolve falso não grava evento" do
    assert_no_difference -> { AuditEvent.count } do
      assert_not AuditEvent.record("category.create", subject: Category.new) { false }
    end
  end

  test "bloco que falha não grava evento" do
    assert_no_difference -> { AuditEvent.count } do
      assert_raises(RuntimeError) { AuditEvent.record("user.suspend", subject: users(:maria)) { raise "falhou" } }
    end
  end

  test "evento que não grava desfaz a ação do bloco" do
    assert_raises(ActiveRecord::RecordInvalid) do
      AuditEvent.record("acao.desconhecida", subject: users(:maria)) { users(:maria).suspend! }
    end

    assert_not users(:maria).reload.suspended?
  end

  test "o alvo é lido depois do bloco" do
    category = Category.new(name: "Limpeza", slug: "limpeza", position: 9)

    AuditEvent.record("category.create", subject: category) { category.save! }

    assert_equal category.id, AuditEvent.recent.first.subject_id
  end

  test "é só inserção" do
    event = audit_events(:suspendeu_paulo)

    assert_raises(ActiveRecord::ReadOnlyRecord) { event.update!(action: "user.reactivate") }
    assert_raises(ActiveRecord::ReadOnlyRecord) { event.destroy }
  end

  test "expired: evento de conta vence em 6 meses e os demais em 1 ano" do
    login = audit_events(:login_maria)
    suspension = audit_events(:suspendeu_paulo)

    travel 7.months do
      assert_includes AuditEvent.expired, login
      assert_not_includes AuditEvent.expired, suspension
    end
    travel 13.months do
      assert_includes AuditEvent.expired, suspension
    end
  end

  test "involving pega a conta como autora ou como alvo" do
    events = AuditEvent.involving(users(:paulo).id)

    assert_equal [ audit_events(:suspendeu_paulo) ], events.to_a
  end

  test "excluir a conta apaga os eventos de conta e tira nome, autor e IP dos demais" do
    paulo = users(:paulo)
    carla = users(:carla)
    paulo.destroy!
    Current.session = nil
    carla.destroy!

    suspension = audit_events(:suspendeu_paulo).reload
    assert_nil suspension.subject_label
    assert_nil suspension.actor_id
    assert_nil suspension.ip_address
    assert_equal paulo.id, suspension.subject_id
    assert_equal "Ajudante de pedreiro", audit_events(:encerrou_pedreiro).reload.subject_label

    login_id = audit_events(:login_maria).id
    users(:maria).destroy!
    assert_not AuditEvent.exists?(login_id)
  end
end
