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

  test "pagina de 20 em 20 com o total no subtítulo" do
    create_job_postings(20)

    get category_path(@category)

    assert_select ".list-group-item", 20
    assert_select "body", /21 vagas abertas/
    assert_select "nav.pagy-bootstrap li.next a[href=?]", category_path(@category, page: 2)

    get category_path(@category, page: 2)

    assert_select ".list-group-item", 1
    assert_select ".list-group-item > a", "Ajudante de pedreiro"
  end

  test "com uma página só não mostra a paginação" do
    get category_path(@category)

    assert_select "nav.pagy-bootstrap", 0
  end

  test "página além da última vai para a última" do
    create_job_postings(20)

    get category_path(@category, page: 5)

    assert_redirected_to category_path(@category, page: 2)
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
