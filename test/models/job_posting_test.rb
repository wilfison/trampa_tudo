require "test_helper"

class JobPostingTest < ActiveSupport::TestCase
  def build_job_posting(**attributes)
    JobPosting.new(title: "Diarista", description: "Limpeza às sextas.", user: users(:maria),
                   locality: localities(:sede), employment_type: :diaria, work_mode: :presencial, **attributes)
  end

  test "fixture e vaga nova são válidas" do
    assert job_postings(:pedreiro).valid?
    assert build_job_posting.valid?
  end

  test "exige título, descrição, autor e localidade" do
    job_posting = build_job_posting(title: " ", description: "", user: nil, locality: nil)

    assert_not job_posting.valid?
    assert_includes job_posting.errors[:title], "não pode ficar em branco"
    assert_includes job_posting.errors[:description], "não pode ficar em branco"
    assert job_posting.errors[:user].any?
    assert job_posting.errors[:locality].any?
  end

  test "limita o tamanho de título, descrição e salário" do
    job_posting = build_job_posting(title: "a" * (JobPosting::TITLE_MAX_LENGTH + 1),
                                    description: "a" * (JobPosting::DESCRIPTION_MAX_LENGTH + 1),
                                    salary: "a" * (JobPosting::SALARY_MAX_LENGTH + 1))

    assert_not job_posting.valid?
    assert_equal %i[description salary title], job_posting.errors.attribute_names.sort
  end

  test "tipo e modalidade fora da lista viram erro, não exceção" do
    job_posting = build_job_posting(employment_type: "estagio", work_mode: "")

    assert_not job_posting.valid?
    assert job_posting.errors[:employment_type].any?
    assert job_posting.errors[:work_mode].any?
  end

  test "normaliza título, descrição e salário" do
    job_posting = build_job_posting(title: "  Ajudante   de obra ", description: "\n Texto \n", salary: "  ")

    assert_equal "Ajudante de obra", job_posting.title
    assert_equal "Texto", job_posting.description
    assert_nil job_posting.salary
  end

  test "o município vem da localidade" do
    assert_equal municipalities(:prainha), job_postings(:pedreiro).municipality
  end

  test "recent põe a mais nova primeiro" do
    assert_equal [ job_postings(:eletricista), job_postings(:cozinheira), job_postings(:pedreiro) ], JobPosting.recent.to_a
  end

  test "apagar o usuário apaga as vagas dele" do
    assert_difference -> { JobPosting.count }, -1 do
      users(:maria).destroy
    end
  end

  test "localidade com vaga não é apagada" do
    locality = localities(:pacoval)
    locality.users.each { |user| user.update_column(:locality_id, localities(:sede).id) }

    assert_not locality.destroy
    assert locality.errors[:base].any?
  end

  test "visible esconde as vagas de contas suspensas" do
    assert_includes JobPosting.visible, job_postings(:pedreiro)
    assert_not_includes JobPosting.visible, job_postings(:eletricista)
  end
end
