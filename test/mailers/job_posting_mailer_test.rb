require "test_helper"

class JobPostingMailerTest < ActionMailer::TestCase
  setup do
    @job_posting = job_postings(:pedreiro)
  end

  test "avisa o dono da nova candidatura, sem o telefone do candidato" do
    mail = JobPostingMailer.new_application(job_applications(:ana_pedreiro))

    assert_equal [ "maria@example.com" ], mail.to
    assert_equal "Nova candidatura na vaga \"Ajudante de pedreiro\"", mail.subject
    text = mail.text_part.body.to_s
    assert_includes text, "Ana Costa, de Prainha (Sede), se candidatou"
    assert_includes text, "http://example.com/vagas/#{@job_posting.to_param}"
    assert_not_includes text, "2345678"
    assert_not_includes mail.html_part.body.to_s, "2345678"
  end

  test "não avisa candidatura de conta suspensa nem dono suspenso" do
    users(:ana).update!(suspended_at: Time.current)
    assert_no_mail { JobPostingMailer.new_application(job_applications(:ana_pedreiro)) }

    users(:ana).update!(suspended_at: nil)
    users(:maria).update!(suspended_at: Time.current)
    assert_no_mail { JobPostingMailer.new_application(job_applications(:ana_pedreiro)) }
  end

  test "não avisa candidatura em vaga que a moderação encerrou antes do envio" do
    @job_posting.close_by_admin!(reason: "spam")

    assert_no_mail { JobPostingMailer.new_application(job_applications(:ana_pedreiro)) }
  end

  test "lembra o prazo acabando com o link para renovar" do
    @job_posting.update!(deadline_on: Date.current + 3)

    mail = JobPostingMailer.deadline_approaching(@job_posting)

    assert_equal [ "maria@example.com" ], mail.to
    assert_equal "Sua vaga \"Ajudante de pedreiro\" vence em breve", mail.subject
    assert_includes mail.text_part.body.to_s, I18n.l(@job_posting.deadline_on, format: :long)
    assert_includes mail.html_part.body.to_s, "Renovar o prazo"
  end

  test "não lembra o prazo de vaga encerrada ou renovada antes do envio" do
    @job_posting.update!(deadline_on: Date.current + 3)
    @job_posting.renew!
    assert_no_mail { JobPostingMailer.deadline_approaching(@job_posting) }

    @job_posting.close!
    assert_no_mail { JobPostingMailer.deadline_approaching(@job_posting) }
  end

  test "não avisa o dono com o e-mail trocado e ainda não confirmado" do
    users(:maria).update_columns(email_verified_at: nil)

    assert_no_mail { JobPostingMailer.new_application(job_applications(:ana_pedreiro)) }
  end

  test "o texto puro sai sem escapar HTML" do
    @job_posting.update!(title: "Garçom & \"chefe\" D'Ávila")

    text = JobPostingMailer.new_application(job_applications(:ana_pedreiro)).text_part.body.to_s

    assert_includes text, "à vaga \"Garçom & \"chefe\" D'Ávila\"."
    assert_includes text, "\n-- \n"
  end

  test "avisa o vencimento só se a vaga segue vencida" do
    job_posting = job_postings(:vencida)

    mail = JobPostingMailer.expired(job_posting)
    assert_equal [ "joao@example.com" ], mail.to
    assert_equal "Sua vaga \"Pescador para a safra\" venceu", mail.subject

    job_posting.renew!
    assert_no_mail { JobPostingMailer.expired(job_posting) }
  end

  test "avisa o encerramento pela moderação, se não foi reaberta" do
    @job_posting.close_by_admin!(reason: "spam", note: "Propaganda de loja.")

    mail = JobPostingMailer.closed_by_admin(@job_posting)
    assert_equal "Sua vaga \"Ajudante de pedreiro\" foi encerrada pela moderação", mail.subject
    assert_not_includes mail.text_part.body.to_s, "Renovar"
    [ mail.text_part, mail.html_part ].each do |part|
      assert_includes part.body.to_s, "Spam ou propaganda"
      assert_includes part.body.to_s, "Propaganda de loja."
      assert_includes part.body.to_s, "não tem mais acesso aos candidatos"
    end

    @job_posting.reopen!
    assert_no_mail { JobPostingMailer.closed_by_admin(@job_posting) }
  end

  private
    def assert_no_mail(&)
      assert_nil yield.message.to
    end
end
