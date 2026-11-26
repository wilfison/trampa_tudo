require "test_helper"

class ReportTest < ActiveSupport::TestCase
  def build_report(**attributes)
    Report.new(job_posting: job_postings(:eletricista), user: users(:joao), reason: "golpe", **attributes)
  end

  test "válida com motivo e sem detalhe" do
    assert build_report.valid?
    assert build_report.pending?
  end

  test "motivo é obrigatório e precisa estar na lista" do
    assert_not build_report(reason: nil).valid?
    assert_not build_report(reason: "x").valid?
  end

  test "detalhe é obrigatório em outro motivo e tem limite" do
    assert_not build_report(reason: "outro", details: "   ").valid?
    assert build_report(reason: "outro", details: "Pede Pix adiantado.").valid?
    assert_not build_report(details: "a" * (Report::DETAILS_MAX_LENGTH + 1)).valid?
  end

  test "detalhe em branco vira nil" do
    assert_nil build_report(details: "  ").details
  end

  test "uma denúncia por usuário por vaga" do
    report = build_report(job_posting: job_postings(:pedreiro))

    assert_not report.valid?
    assert_includes report.errors[:base], "Você já denunciou esta vaga."
  end

  test "o dono não denuncia a própria vaga" do
    report = build_report(user: users(:paulo))

    assert_not report.valid?
    assert_includes report.errors[:base], "Você não pode denunciar a própria vaga."
  end

  test "review! marca só as pendentes da vaga" do
    Report.review!(job_postings(:cozinheira), "resolved", until_id: Report.maximum(:id))

    assert reports(:outro_cozinheira).reload.resolved?
    assert_not_nil reports(:outro_cozinheira).reviewed_at
    assert reports(:descartada_cozinheira).reload.dismissed?
    assert reports(:golpe_pedreiro).reload.pending?
  end

  test "review! recusa resultado fora da lista" do
    assert_raises(ArgumentError) { Report.review!(job_postings(:cozinheira), "pending", until_id: Report.maximum(:id)) }
  end

  test "review! deixa pendente a denúncia que chegou depois da que o admin viu" do
    seen = reports(:spam_pedreiro).id
    newer = Report.create!(job_posting: job_postings(:pedreiro), user: users(:lucas), reason: "golpe")

    Report.review!(job_postings(:pedreiro), "dismissed", until_id: [ seen, reports(:golpe_pedreiro).id ].max)

    assert reports(:golpe_pedreiro).reload.dismissed?
    assert newer.reload.pending?
  end

  test "a fila ignora as pendentes de contas suspensas" do
    users(:maria).suspend!

    assert_not_includes Report.queued, reports(:outro_cozinheira)
    assert_includes Report.queued, reports(:golpe_pedreiro)
  end

  test "apagar a vaga ou a conta apaga as denúncias" do
    assert_difference -> { Report.count }, -2 do
      job_postings(:pedreiro).destroy!
    end

    assert_difference -> { Report.where(user: users(:maria)).count }, -1 do
      users(:maria).destroy!
    end
  end
end
