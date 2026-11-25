require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  def create_job_posting(title, category: categories(:construcao), created_at: Time.current)
    users(:joao).job_postings.create!(title:, description: "Obra.", category:, locality: localities(:sede),
                                      employment_type: :diaria, work_mode: :presencial, created_at:)
  end

  def section(category)
    css_select(".card").find { it.at_css(".card-title a[href='#{category_path(category)}']") }
  end

  test "lista as vagas sem login, em seções por categoria na ordem da categoria" do
    get root_path

    assert_response :success
    assert_equal [ "Construção", "Alimentação" ], css_select(".card-title a").map(&:text)

    construcao = section(categories(:construcao))
    assert_equal [ "Ajudante de pedreiro" ], construcao.css(".list-group-item > a").map(&:text)
    assert_match(/2 candidaturas/, construcao.text)
    assert_match(/1 vaga\b/, construcao.at_css(".badge").text)

    alimentacao = section(categories(:alimentacao))
    item = alimentacao.at_css(".list-group-item").text
    assert_match(/Cozinheira para restaurante/, item)
    assert_match(/Pacoval/, item)
    assert_match(/João Lima/, item)
    assert_match(/CLT/, item)
    assert_match(/0 candidaturas/, item)
  end

  test "cada seção mostra as mais recentes até o limite e o link para todas" do
    extra = HomeController::SECTION_LIMIT
    extra.times { |i| create_job_posting("Servente #{i}", created_at: i.minutes.ago) }

    get root_path

    construcao = section(categories(:construcao))
    titles = construcao.css(".list-group-item > a").map(&:text)
    assert_equal (0...extra).map { "Servente #{it}" }, titles
    assert_match(/#{extra + 1} vagas/, construcao.at_css(".badge").text)
    assert_equal category_path(categories(:construcao)), construcao.at_css(".card-footer a")["href"]
    assert_match(/Ver todas as #{extra + 1} vagas/, construcao.at_css(".card-footer").text)
    assert_nil section(categories(:alimentacao)).at_css(".card-footer")
  end

  test "categoria sem vaga aberta não aparece" do
    get root_path

    assert_nil section(categories(:outros))
  end

  test "sem vagas mostra o aviso" do
    JobPosting.destroy_all

    get root_path

    assert_select ".card", /Ainda não há vagas publicadas/
  end

  test "esconde as vagas de contas suspensas" do
    get root_path

    assert_select "a", text: job_postings(:eletricista).title, count: 0
    assert_match(/1 vaga\b/, section(categories(:construcao)).at_css(".badge").text)
  end

  test "o número de candidaturas ignora as de contas suspensas" do
    users(:ana).update_columns(suspended_at: Time.current)

    get root_path

    assert_select ".list-group-item", text: /Ajudante de pedreiro.*1 candidatura\b/m
  end

  test "esconde as vagas encerradas e as vencidas" do
    get root_path

    assert_select "a", text: "Babá para as tardes", count: 0
    assert_select "a", text: "Pescador para a safra", count: 0
    assert_select "a", text: "Ajudante de pedreiro"
  end
end
