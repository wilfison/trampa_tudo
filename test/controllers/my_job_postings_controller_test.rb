require "test_helper"

class MyJobPostingsControllerTest < ActionDispatch::IntegrationTest
  test "exige login" do
    get my_job_postings_path

    assert_redirected_to new_session_path
  end

  test "lista só as vagas do usuário, inclusive as encerradas, com o estado" do
    sign_in_as users(:maria)

    get my_job_postings_path

    assert_response :success
    assert_select ".list-group-item", 2
    assert_select ".list-group-item", text: /Ajudante de pedreiro.*Aberta até.*2 candidaturas/m
    assert_select ".list-group-item", text: /Babá para as tardes.*Encerrada/m
    assert_select "a", text: "Cozinheira para restaurante", count: 0
  end

  test "mostra a vaga vencida" do
    sign_in_as users(:joao)

    get my_job_postings_path

    assert_select ".list-group-item", text: /Pescador para a safra.*Prazo vencido/m
  end

  test "sem vagas mostra o aviso" do
    sign_in_as users(:ana)

    get my_job_postings_path

    assert_select ".card", /Você ainda não publicou nenhuma vaga/
  end
end
