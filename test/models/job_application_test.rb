require "test_helper"

class JobApplicationTest < ActiveSupport::TestCase
  test "candidatura nova é válida" do
    assert JobApplication.new(job_posting: job_postings(:cozinheira), user: users(:maria)).valid?
  end

  test "não se candidata duas vezes à mesma vaga" do
    job_application = JobApplication.new(job_posting: job_postings(:pedreiro), user: users(:joao))

    assert_not job_application.valid?
    assert_includes job_application.errors[:base], "Você já se candidatou a esta vaga."
  end

  test "o dono não se candidata à própria vaga" do
    job_application = JobApplication.new(job_posting: job_postings(:pedreiro), user: users(:maria))

    assert_not job_application.valid?
    assert_includes job_application.errors[:base], "Você não pode se candidatar à própria vaga."
  end

  test "o contador da vaga sobe e desce" do
    job_posting = job_postings(:cozinheira)

    job_application = job_posting.job_applications.create!(user: users(:ana))
    assert_equal 1, job_posting.reload.job_applications_count

    job_application.destroy!
    assert_equal 0, job_posting.reload.job_applications_count
  end

  test "apagar a vaga ou o candidato apaga a candidatura" do
    assert_difference -> { JobApplication.count }, -2 do
      job_postings(:pedreiro).destroy!
    end

    job_postings(:cozinheira).job_applications.create!(user: users(:ana))
    assert_difference -> { JobApplication.count }, -1 do
      users(:ana).destroy!
    end
  end

  test "não se candidata a vaga encerrada nem vencida" do
    %i[ encerrada vencida ].each do |name|
      job_application = JobApplication.new(job_posting: job_postings(name), user: users(:ana))

      assert_not job_application.valid?
      assert_includes job_application.errors[:base], "Esta vaga não recebe mais candidaturas."
    end
  end

  test "candidatura antiga segue válida depois que a vaga fecha" do
    job_application = job_applications(:joao_pedreiro)
    job_postings(:pedreiro).close!

    assert job_application.reload.valid?
  end

  test "contact_url monta o discador e o WhatsApp com o celular do candidato" do
    job_application = job_applications(:joao_pedreiro)

    assert_equal "tel:+5593993456789", job_application.contact_url("phone")
    assert_equal "https://wa.me/5593993456789", job_application.contact_url("whatsapp")
    assert_raises(ArgumentError) { job_application.contact_url("sms") }
  end

  test "register_contact_attempt! soma a tentativa e grava a data" do
    job_application = job_applications(:joao_pedreiro)

    freeze_time do
      2.times { job_application.register_contact_attempt! }

      job_application.reload
      assert_equal 2, job_application.contact_attempts_count
      assert_equal Time.current, job_application.last_contact_attempt_at
    end
  end

  test "sem celular não é contatável" do
    job_application = job_applications(:joao_pedreiro)
    assert job_application.contactable?

    job_application.user.phone = nil
    assert_not job_application.contactable?
  end
end
