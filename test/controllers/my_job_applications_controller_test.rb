require "test_helper"

class MyJobApplicationsControllerTest < ActionDispatch::IntegrationTest
  setup { @joao = users(:joao) }

  test "exige login" do
    get my_job_applications_path

    assert_redirected_to new_session_path
  end

  test "lista as candidaturas do usuário com o estado de cada vaga" do
    # Duas candidaturas: o Bullet só acusa N+1 com 2 ou mais registros.
    faxina = JobPosting.create!(user: users(:ana), locality: localities(:sede), category: categories(:outros), title: "Faxina semanal",
                                description: "Casa pequena.", employment_type: :diaria, work_mode: :presencial)
    JobApplication.create!(job_posting: faxina, user: @joao)
    job_postings(:pedreiro).close!
    sign_in_as @joao

    get my_job_applications_path

    assert_response :success
    assert_select ".list-group-item", 2
    assert_select ".list-group-item", text: /Ajudante de pedreiro.*Encerrada.*Maria Souza/m
    assert_select ".list-group-item", text: /Faxina semanal.*Aberta até.*Ana Costa/m
  end

  test "vaga de autor suspenso aparece como indisponível, sem link" do
    JobApplication.create!(job_posting: job_postings(:eletricista), user: @joao)
    sign_in_as @joao

    get my_job_applications_path

    assert_select ".list-group-item", text: /Eletricista para reforma.*Indisponível/m
    assert_select "a[href='#{job_posting_path(job_postings(:eletricista))}']", 0
  end

  test "sem candidaturas mostra o aviso" do
    sign_in_as users(:maria)

    get my_job_applications_path

    assert_select ".card", /Você ainda não se candidatou/
  end

  test "pagina de 20 em 20" do
    create_job_postings(20, user: users(:maria))
    now = Time.current
    JobApplication.insert_all!(JobPosting.where(title: "Vaga em lote 1"..).where(user: users(:maria)).ids.map do |id|
      { job_posting_id: id, user_id: @joao.id, created_at: now, updated_at: now }
    end)
    sign_in_as @joao

    get my_job_applications_path
    assert_select ".list-group-item", 20
    assert_select "nav.pagy-bootstrap li.next a[href=?]", my_job_applications_path(page: 2)

    get my_job_applications_path(page: 2)
    assert_select ".list-group-item", 1
  end
end
