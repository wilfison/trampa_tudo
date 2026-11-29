require "test_helper"

class JobPostingTest < ActiveSupport::TestCase
  def build_job_posting(**attributes)
    JobPosting.new(title: "Diarista", description: "Limpeza às sextas.", user: users(:maria),
                   category: categories(:outros), locality: localities(:sede), employment_type: :diaria, work_mode: :presencial, **attributes)
  end

  test "fixture e vaga nova são válidas" do
    assert job_postings(:pedreiro).valid?
    assert build_job_posting.valid?
  end

  test "exige título, descrição, autor, categoria e localidade" do
    job_posting = build_job_posting(title: " ", description: "", user: nil, locality: nil, category: nil)

    assert_not job_posting.valid?
    assert_includes job_posting.errors[:title], "não pode ficar em branco"
    assert_includes job_posting.errors[:description], "não pode ficar em branco"
    assert job_posting.errors[:user].any?
    assert job_posting.errors[:locality].any?
    assert job_posting.errors[:category].any?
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
    assert_equal %i[ eletricista cozinheira pedreiro encerrada vencida ].map { job_postings(it) }, JobPosting.recent.to_a
  end

  test "apagar o usuário apaga as vagas dele" do
    assert_difference -> { JobPosting.count }, -2 do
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

  test "prazo padrão é hoje + 30 dias" do
    assert_equal Date.current + 30, build_job_posting.deadline_on
  end

  test "prazo vai de hoje até hoje + 60 dias" do
    assert build_job_posting(deadline_on: Date.current).valid?
    assert build_job_posting(deadline_on: Date.current + 60).valid?

    past = build_job_posting(deadline_on: Date.yesterday)
    assert_not past.valid?
    assert_includes past.errors[:deadline_on], "não pode ser uma data passada"

    too_far = build_job_posting(deadline_on: Date.current + 61)
    assert_not too_far.valid?
    assert_includes too_far.errors[:deadline_on], "pode ser no máximo 60 dias a partir de hoje"

    assert_not build_job_posting(deadline_on: nil).valid?
  end

  test "editar vaga vencida sem mexer no prazo é válido" do
    job_posting = job_postings(:vencida)

    assert job_posting.update(title: "Pescador experiente")
  end

  test "open esconde as vagas encerradas e as vencidas" do
    today = build_job_posting(deadline_on: Date.current).tap(&:save!)

    assert_equal [ today, job_postings(:eletricista), job_postings(:cozinheira), job_postings(:pedreiro) ].sort,
                 JobPosting.open.to_a.sort
  end

  test "status: aberta, encerrada (mesmo vencida) e vencida" do
    assert_equal :open, job_postings(:pedreiro).status
    assert_equal :closed, job_postings(:encerrada).status
    assert_equal :expired, job_postings(:vencida).status

    job_postings(:vencida).update_columns(closed_at: Time.current)
    assert_equal :closed, job_postings(:vencida).reload.status
  end

  test "close! encerra e renew! reabre com prazo de hoje + 30" do
    job_posting = job_postings(:pedreiro)

    job_posting.close!
    assert job_posting.closed?
    assert_not job_posting.open?

    job_posting.renew!
    assert job_posting.open?
    assert_nil job_posting.closed_at
    assert_equal Date.current + 30, job_posting.deadline_on
  end

  test "renew! reabre a vaga vencida" do
    job_posting = job_postings(:vencida)

    job_posting.renew!

    assert job_posting.reload.open?
  end

  test "renovável quando encerrada ou com prazo menor que hoje + 30" do
    assert job_postings(:encerrada).renewable?
    assert job_postings(:vencida).renewable?
    assert job_postings(:pedreiro).renewable?
    assert_not build_job_posting(deadline_on: Date.current + 40).renewable?
  end

  test "encerrada pelo admin não é renovável e só reopen! reabre, com o mesmo prazo" do
    job_posting = job_postings(:vencida)

    job_posting.close_by_admin!(reason: "spam")
    assert job_posting.closed_by_admin?
    assert_not job_posting.renewable?

    job_posting.reopen!
    assert_nil job_posting.closed_at
    assert_not job_posting.closed_by_admin?
    assert_equal :expired, job_posting.status
  end

  test "a moderação mantém a data em que o dono encerrou e some de visible" do
    job_posting = job_postings(:encerrada)
    closed_at = job_posting.closed_at

    job_posting.close_by_admin!(reason: "spam")

    assert_equal closed_at, job_posting.reload.closed_at
    assert_not_includes JobPosting.visible, job_posting
  end

  test "encerrar como dono não tira a trava da moderação" do
    job_posting = job_postings(:pedreiro)
    job_posting.close_by_admin!(reason: "spam")

    job_posting.close!

    assert job_posting.reload.closed_by_admin?
  end

  test "a moderação encerra com o motivo e a observação, e reabrir ou renovar os limpa" do
    job_posting = job_postings(:pedreiro)

    job_posting.close_by_admin!(reason: "golpe", note: "  Pede pix adiantado.  ")
    assert job_posting.reload.moderation_golpe?
    assert_equal "Pede pix adiantado.", job_posting.moderation_note

    job_posting.reopen!
    assert_nil job_posting.moderation_reason
    assert_nil job_posting.moderation_note

    job_posting.close_by_admin!(reason: "spam", note: "Loja.")
    job_posting.renew!
    assert_nil job_posting.reload.moderation_reason
    assert_nil job_posting.moderation_note
  end

  test "a observação da moderação conta a quebra de linha do textarea como um caractere" do
    job_posting = job_postings(:pedreiro)
    note = "#{'a' * 249}\r\n#{'b' * 250}"

    job_posting.close_by_admin!(reason: "golpe", note:)
    assert_equal Report::DETAILS_MAX_LENGTH, job_posting.reload.moderation_note.length
  end

  test "a moderação não encerra sem motivo, nem com observação longa demais" do
    job_posting = job_postings(:pedreiro)

    assert_raises(ActiveRecord::RecordInvalid) { job_posting.close_by_admin!(reason: nil) }
    assert_raises(ActiveRecord::RecordInvalid) { job_posting.close_by_admin!(reason: "chato") }
    assert_raises(ActiveRecord::RecordInvalid) do
      job_posting.close_by_admin!(reason: "spam", note: "a" * (Report::DETAILS_MAX_LENGTH + 1))
    end
    assert_not job_posting.reload.closed?
  end

  test "vaga encerrada pela moderação antes do motivo continua válida" do
    job_posting = job_postings(:pedreiro)
    job_posting.update_columns(closed_at: Time.current, closed_by_admin: true)

    assert job_posting.reload.valid?
  end

  test "finished pega as encerradas e as vencidas" do
    assert_equal %w[ encerrada vencida ].map { job_postings(it) }.sort, JobPosting.finished.sort
  end

  test "busca ignora acento e maiúscula e acha pelo radical" do
    JobPosting.refresh_search_vectors

    assert_equal [ job_postings(:eletricista) ], JobPosting.search("ELETRICISTA").to_a
    assert_equal [ job_postings(:pedreiro) ], JobPosting.search("pedreiros").to_a
    assert_equal [ job_postings(:cozinheira) ], JobPosting.search("almoco").to_a
  end

  test "busca aceita a sintaxe do websearch" do
    JobPosting.refresh_search_vectors

    assert_includes JobPosting.search("obra"), job_postings(:pedreiro)
    assert_empty JobPosting.search("obra -pedreiro")
    assert_equal [ job_postings(:pedreiro) ], JobPosting.search('"rua principal"').to_a
    assert_empty JobPosting.search('"principal rua"')
  end

  test "busca põe o título na frente da descrição" do
    in_description = build_job_posting(title: "Ajudante geral", description: "Serviço de pintura de muro.")
    in_title = build_job_posting(title: "Pintura de casa", description: "Duas paredes.")
    in_description.save!
    in_title.save!

    assert_equal [ in_title, in_description ], JobPosting.search("pintura").to_a
  end

  test "salvar atualiza o vetor de busca quando o texto muda" do
    job_posting = build_job_posting
    job_posting.save!
    assert_equal [ job_posting ], JobPosting.search("diarista").to_a

    job_posting.update!(title: "Faxineira")

    assert_empty JobPosting.search("diarista")
    assert_equal [ job_posting ], JobPosting.search("faxineira").to_a
  end

  test "to_param junta o id e o título em slug, cortado" do
    job_posting = job_postings(:pedreiro)
    assert_equal "#{job_posting.id}-ajudante-de-pedreiro", job_posting.to_param

    job_posting.title = "!!!"
    assert_equal job_posting.id.to_s, job_posting.to_param

    job_posting.title = "Ajudante de pedreiro para obra residencial no bairro centro com experiência"
    assert_equal "#{job_posting.id}-ajudante-de-pedreiro-para-obra-residencial-no-bairro-centro", job_posting.to_param

    assert_nil build_job_posting.to_param
  end
end
