require "test_helper"

class CategoriesControllerTest < ActionDispatch::IntegrationTest
  setup { @category = categories(:construcao) }

  test "lista as vagas abertas da categoria sem login, a mais nova primeiro" do
    # Duas vagas: o Bullet só vê N+1 com 2 ou mais.
    users(:joao).job_postings.create!(title: "Servente de obra", description: "Obra.", category: @category,
                                      locality: localities(:pacoval), employment_type: :bico,
                                      work_mode: :presencial)

    get category_path(@category)

    assert_response :success
    assert_select "h1", /Construção/
    assert_select ".list-group-item > a", 2
    assert_select ".list-group-item:first-child > a", "Servente de obra"
    assert_select ".list-group-item:last-child", /Ajudante de pedreiro.*2 candidaturas/m
  end

  test "acima do teto mostra o total e avisa que a lista está cortada" do
    original_limit = HomeController::JOB_POSTINGS_LIMIT
    HomeController.send(:remove_const, :JOB_POSTINGS_LIMIT)
    HomeController.const_set(:JOB_POSTINGS_LIMIT, 1)
    users(:joao).job_postings.create!(title: "Servente de obra", description: "Obra.", category: @category,
                                      locality: localities(:pacoval), employment_type: :bico,
                                      work_mode: :presencial)

    get category_path(@category)

    assert_select ".list-group-item", 1
    assert_select "body", /2 vagas abertas/
    assert_select ".card-footer", /Mostrando as 1 mais recentes de 2/
  ensure
    HomeController.send(:remove_const, :JOB_POSTINGS_LIMIT)
    HomeController.const_set(:JOB_POSTINGS_LIMIT, original_limit)
  end

  test "sem corte não mostra o aviso" do
    get category_path(@category)

    assert_select ".card-footer", 0
  end

  test "usa o slug na URL" do
    assert_equal "/categorias/construcao", category_path(@category)
  end

  test "esconde vagas de conta suspensa, encerradas e vencidas" do
    get category_path(categories(:outros))

    assert_select ".list-group-item", 0
    assert_select ".card", /Nenhuma vaga aberta nesta categoria/

    get category_path(@category)
    assert_select "a", text: job_postings(:eletricista).title, count: 0
  end

  test "slug inexistente dá 404" do
    get category_path(id: "nao-existe")

    assert_response :not_found
  end
end
