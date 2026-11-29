require "test_helper"

class Admin::DashboardTest < ActiveSupport::TestCase
  setup { @dashboard = Admin::Dashboard.new }

  test "conta as vagas por situação, com a moderação dentro das encerradas" do
    job_postings(:cozinheira).close_by_admin!(reason: "spam")

    assert_equal({ open: 2, closed: 2, expired: 1, closed_by_admin: 1 }, @dashboard.job_posting_counts)
  end

  test "conta as contas ativas, suspensas e as ativas sem e-mail confirmado" do
    assert_equal({ active: 6, suspended: 1, unverified: 1 }, @dashboard.user_counts)
  end

  test "conta o que entrou nos últimos 7 e 30 dias" do
    assert_equal({ 7 => 3, 30 => 4 }, @dashboard.recent_counts[:job_postings])
    assert_equal({ 7 => 2, 30 => 2 }, @dashboard.recent_counts[:job_applications])
  end

  test "conta as vagas na fila de denúncias, sem as de quem foi suspenso" do
    assert_equal 2, @dashboard.pending_reports_count

    users(:joao).suspend!
    users(:ana).suspend!

    assert_equal 1, Admin::Dashboard.new.pending_reports_count
  end

  test "lista as vagas e as contas mais recentes" do
    assert_equal job_postings(:eletricista), @dashboard.recent_job_postings.first
    assert_operator @dashboard.recent_job_postings.size, :<=, Admin::Dashboard::RECENT_LIMIT
    assert_equal User.recent.first, @dashboard.recent_users.first
  end

  test "totais de candidaturas e categorias" do
    assert_equal JobApplication.count, @dashboard.job_applications_count
    assert_equal 3, @dashboard.categories_count
  end
end
