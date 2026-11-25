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
end
