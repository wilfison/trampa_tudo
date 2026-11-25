require "test_helper"

class JobPosting::FilterTest < ActiveSupport::TestCase
  def results(**attributes)
    JobPosting::Filter.new(attributes).apply(JobPosting.all).to_a
  end

  test "sem filtro mostra as abertas, a mais nova primeiro" do
    assert_equal %i[ eletricista cozinheira pedreiro ].map { job_postings(it) }, results
  end

  test "filtra por situação" do
    assert_equal %i[ encerrada vencida ].map { job_postings(it) }, results(status: "finished")
    assert_equal 5, results(status: "all").size
  end

  test "filtra por categoria, localidade, tipo e modalidade" do
    assert_equal %i[ eletricista pedreiro ].map { job_postings(it) }, results(category: "construcao")
    assert_equal [ job_postings(:cozinheira) ], results(locality_id: localities(:pacoval).id.to_s)
    assert_equal [ job_postings(:pedreiro) ], results(employment_type: "diaria")
    assert_empty results(work_mode: "remoto")
  end

  test "combina busca e filtros" do
    JobPosting.refresh_search_vectors

    assert_equal [ job_postings(:pedreiro) ], results(q: "obra", category: "construcao")
    assert_empty results(q: "obra", category: "alimentacao")
    assert_equal [ job_postings(:encerrada) ], results(q: "criancas", status: "finished")
  end

  test "ignora valor fora da lista" do
    expected = results

    assert_equal expected, results(category: "nao-existe", locality_id: "abc", employment_type: "x", work_mode: "y",
                                   status: "z")
    assert_equal expected, results(locality_id: "0")
  end

  test "busca só de stopwords não filtra" do
    JobPosting.refresh_search_vectors

    assert_equal results, results(q: "de para")
  end

  test "corta o termo de busca longo" do
    filter = JobPosting::Filter.new(q: "  obra  #{'x' * 200}")

    assert_equal JobPosting::Filter::QUERY_MAX_LENGTH, filter.search_term.length
    assert filter.search_term.start_with?("obra x")
  end

  test "any? só com filtro além do padrão" do
    assert_not JobPosting::Filter.new.any?
    assert_not JobPosting::Filter.new(status: "open", q: " ").any?
    assert JobPosting::Filter.new(status: "all").any?
    assert JobPosting::Filter.new(q: "obra").any?
    assert_not JobPosting::Filter.new(category: "nao-existe", locality_id: "abc", employment_type: "x").any?
  end
end
