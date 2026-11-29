require "test_helper"

class JobApplicationMailerTest < ActionMailer::TestCase
  setup do
    @job_application = job_applications(:ana_pedreiro)
    @job_posting = @job_application.job_posting
  end

  test "avisa o candidato da vaga encerrada pelo dono" do
    @job_posting.close!

    mail = JobApplicationMailer.job_posting_closed(@job_application)

    assert_equal [ "ana.costa@example.com" ], mail.to
    assert_equal "A vaga \"Ajudante de pedreiro\" foi encerrada", mail.subject
    assert_includes mail.text_part.body.to_s, "foi encerrada pelo dono"
    assert_includes mail.text_part.body.to_s, "http://example.com/minhas-candidaturas"
  end

  test "diz que a vaga vencida chegou ao fim do prazo" do
    @job_posting.update_columns(deadline_on: Date.yesterday)

    assert_includes JobApplicationMailer.job_posting_closed(@job_application).text_part.body.to_s, "chegou ao fim do prazo"
  end

  test "não avisa se a vaga reabriu, foi encerrada pela moderação ou alguém está suspenso" do
    assert_nil JobApplicationMailer.job_posting_closed(@job_application).message.to

    @job_posting.close_by_admin!(reason: "spam")
    assert_nil JobApplicationMailer.job_posting_closed(@job_application).message.to

    @job_posting.update!(closed_by_admin: false)
    users(:ana).update!(suspended_at: Time.current)
    assert_nil JobApplicationMailer.job_posting_closed(@job_application.reload).message.to

    users(:ana).update!(suspended_at: nil, email_verified_at: nil)
    assert_nil JobApplicationMailer.job_posting_closed(@job_application.reload).message.to

    users(:ana).update_columns(email_verified_at: Time.current)
    users(:maria).update!(suspended_at: Time.current)
    assert_nil JobApplicationMailer.job_posting_closed(@job_application.reload).message.to
  end
end
