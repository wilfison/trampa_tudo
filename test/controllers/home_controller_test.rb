require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "lista as vagas sem login, a mais nova primeiro" do
    get root_path

    assert_response :success
    assert_select ".list-group-item", 2
    assert_select ".list-group-item:first-child a", "Cozinheira para restaurante"
    assert_select ".list-group-item:first-child", /Pacoval/
    assert_select ".list-group-item:first-child", /João Lima/
    assert_select ".list-group-item:first-child", /CLT/
    assert_select ".list-group-item:first-child", /0 candidaturas/
    assert_select ".list-group-item:last-child", /2 candidaturas/
  end

  test "mostra no máximo o teto de vagas" do
    original_limit = HomeController::JOB_POSTINGS_LIMIT
    HomeController.send(:remove_const, :JOB_POSTINGS_LIMIT)
    HomeController.const_set(:JOB_POSTINGS_LIMIT, 1)

    get root_path

    assert_select ".list-group-item", 1
  ensure
    HomeController.send(:remove_const, :JOB_POSTINGS_LIMIT)
    HomeController.const_set(:JOB_POSTINGS_LIMIT, original_limit)
  end

  test "sem vagas mostra o aviso" do
    JobPosting.destroy_all

    get root_path

    assert_select ".card", /Ainda não há vagas publicadas/
  end

  test "esconde as vagas de contas suspensas" do
    get root_path

    assert_select "a", text: job_postings(:eletricista).title, count: 0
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
