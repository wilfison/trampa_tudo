require "test_helper"

class Admin::JobPostingClosuresControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:carla)
    @job_posting = job_postings(:pedreiro)
  end

  test "encerra a vaga e volta para onde veio" do
    referer = admin_job_postings_url(q: "pedreiro")

    post admin_job_posting_closure_path(@job_posting), params: { reason: "golpe", note: "  Pede pix adiantado. " },
                                                       headers: { "Referer" => referer }

    assert_redirected_to referer
    assert_response :see_other
    assert_equal "Vaga \"Ajudante de pedreiro\" encerrada.", flash[:notice]
    assert @job_posting.reload.closed_by_admin?
    assert_not @job_posting.open?
    assert @job_posting.moderation_golpe?
    assert_equal "Pede pix adiantado.", @job_posting.moderation_note
    assert_equal "Golpe ou fraude", AuditEvent.about(@job_posting).recent.first.metadata["reason"]
    assert_equal 2, @job_posting.reports.pending.count, "sem until_id, as denúncias continuam pendentes"
    assert_enqueued_email_with JobPostingMailer, :closed_by_admin, args: [ @job_posting ]
    assert_no_enqueued_jobs only: NotifyApplicantsOfClosureJob
  end

  test "encerrar de novo não avisa o dono de novo" do
    @job_posting.close_by_admin!(reason: "spam")

    post admin_job_posting_closure_path(@job_posting), params: { reason: "golpe" }

    assert_no_enqueued_emails
    assert @job_posting.reload.moderation_spam?, "mantém o motivo do primeiro encerramento"
  end

  test "vaga encerrada pelo dono passa a ser da moderação" do
    job_posting = job_postings(:encerrada)

    post admin_job_posting_closure_path(job_posting), params: { reason: "falsa" }

    assert_redirected_to admin_job_postings_path
    assert job_posting.reload.closed_by_admin?
  end

  test "sem motivo válido, não encerra" do
    assert_no_difference "AuditEvent.count" do
      [ {}, { reason: "" }, { reason: "chato" } ].each do |params|
        post admin_job_posting_closure_path(@job_posting), params: params

        assert_equal "Escolha o motivo do encerramento.", flash[:alert]
        assert_not @job_posting.reload.closed?
      end
    end
    assert_no_enqueued_emails
  end

  test "com until_id, resolve as denúncias pendentes até ela" do
    seen, unseen = [ reports(:golpe_pedreiro), reports(:spam_pedreiro) ].sort_by(&:id)

    assert_difference -> { AuditEvent.about(@job_posting).count }, 2 do
      post admin_job_posting_closure_path(@job_posting), params: { reason: "spam", until_id: seen.id }
    end

    assert @job_posting.reload.closed_by_admin?
    assert seen.reload.resolved?
    assert unseen.reload.pending?, "a denúncia mais nova que o admin não viu fica na fila"
    resolve = AuditEvent.about(@job_posting).find_by!(action: "reports.resolve")
    assert_equal 1, resolve.metadata["count"]
  end

  test "não resolve a denúncia pendente de conta suspensa, fora da fila" do
    suspended = reports(:golpe_pedreiro)
    suspended.user.suspend!

    post admin_job_posting_closure_path(@job_posting),
         params: { reason: "spam", until_id: @job_posting.reports.maximum(:id) }

    assert suspended.reload.pending?
    assert reports(:spam_pedreiro).reload.resolved?
  end

  test "observação longa demais não encerra e volta com o erro" do
    post admin_job_posting_closure_path(@job_posting),
         params: { reason: "golpe", note: "a" * (Report::DETAILS_MAX_LENGTH + 1) }

    assert_response :see_other
    assert_match "Observação da moderação", flash[:alert]
    assert_not @job_posting.reload.closed?
    assert_no_enqueued_emails
  end

  test "encerrar de novo avisa que a vaga já estava encerrada" do
    @job_posting.close_by_admin!(reason: "spam")

    post admin_job_posting_closure_path(@job_posting), params: { reason: "golpe" }

    assert_equal "A vaga já foi encerrada pela moderação.", flash[:alert]
  end

  test "reabrir limpa o motivo" do
    @job_posting.close_by_admin!(reason: "spam", note: "Loja.")

    delete admin_job_posting_closure_path(@job_posting)

    assert_nil @job_posting.reload.moderation_reason
    assert_nil @job_posting.moderation_note
  end

  test "reabre a vaga encerrada pelo admin" do
    @job_posting.close_by_admin!(reason: "spam")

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
