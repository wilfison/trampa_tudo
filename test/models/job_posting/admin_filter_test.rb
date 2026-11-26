require "test_helper"

class JobPosting::AdminFilterTest < ActiveSupport::TestCase
  def results(**attributes)
    JobPosting::AdminFilter.new(attributes).apply(JobPosting.all).to_a
  end

  test "sem filtro mostra todas as situações" do
    assert_equal 5, results.size
    assert_not JobPosting::AdminFilter.new.any?
  end

  test "situação fora da lista volta para todas" do
    assert_equal 5, results(status: "z").size
    assert_equal 3, results(status: "open").size
  end

  test "filtra pelo autor" do
    filter = JobPosting::AdminFilter.new(user_id: users(:maria).id.to_s)

    assert_equal %i[ pedreiro encerrada ].map { job_postings(it) }, filter.apply(JobPosting.all).to_a
    assert_equal users(:maria), filter.selected_user
    assert_predicate filter, :any?
  end

  test "autor que não existe é ignorado" do
    assert_equal 5, results(user_id: "0").size
    assert_not JobPosting::AdminFilter.new(user_id: "0").any?
  end

  test "combina autor e filtros públicos" do
    assert_equal [ job_postings(:encerrada) ], results(user_id: users(:maria).id, status: "finished")
  end
end
