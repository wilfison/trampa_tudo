require "test_helper"

class JobPostingsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = users(:maria)
    @job_posting = job_postings(:pedreiro)
  end

  def valid_params
    { job_posting: { title: "Diarista", description: "Limpeza às sextas.", locality_id: localities(:pacoval).id,
                     employment_type: "bico", work_mode: "presencial", salary: "R$ 100" } }
  end

  test "show é livre e não mostra ações para visitante" do
    get job_posting_path(@job_posting)

    assert_response :success
    assert_select "h1", /Ajudante de pedreiro/
    assert_select "body", /Diária/
    assert_select "body", /R\$ 80 por dia/
    assert_select "body", /publicada em .* de #{@job_posting.created_at.year}/
    assert_select "a[href='#{edit_job_posting_path(@job_posting)}']", 0
  end

  test "show mostra editar e excluir só para o dono" do
    sign_in_as users(:joao)
    get job_posting_path(@job_posting)
    assert_select "a[href='#{edit_job_posting_path(@job_posting)}']", 0

    sign_in_as @owner
    get job_posting_path(@job_posting)
    assert_select "a[href='#{edit_job_posting_path(@job_posting)}']"
  end

  test "visitante vê o botão de entrar para se candidatar" do
    get job_posting_path(@job_posting)

    assert_select "form[action='#{job_posting_job_application_path(@job_posting)}'] button", /Entre para se candidatar/
    assert_select "h2", text: "Candidatos", count: 0
  end

  test "quem não se candidatou vê o botão de candidatar" do
    sign_in_as @owner
    job_posting = job_postings(:cozinheira)

    get job_posting_path(job_posting)

    assert_select "form[action='#{job_posting_job_application_path(job_posting)}'] button", /Candidatar-se/
    assert_select "h2", text: "Candidatos", count: 0
  end

  test "candidato vê a candidatura e o botão de retirar, mas não a lista" do
    sign_in_as users(:joao)

    get job_posting_path(@job_posting)

    assert_select ".alert-success", /Você se candidatou/
    assert_select "form[action='#{job_posting_job_application_path(@job_posting)}'] input[value='delete']"
    assert_select "h2", text: "Candidatos", count: 0
  end

  test "o dono vê os candidatos com nome, localidade e bio" do
    sign_in_as @owner

    get job_posting_path(@job_posting)

    assert_select "h2", "Candidatos"
    assert_select ".list-group-item", 2
    assert_select ".list-group-item:first-child", /João Lima/
    assert_select ".list-group-item:first-child", /Pacoval/
    assert_select ".list-group-item:last-child", /Ana Costa/
    assert_select ".list-group-item:last-child", /Ajudante de obra com experiência/
    assert_select "form[action='#{job_posting_job_application_path(@job_posting)}']", 0
  end

  test "new exige login" do
    get new_job_posting_path

    assert_redirected_to new_session_path
  end

  test "new vem com a localidade do autor" do
    sign_in_as users(:joao)

    get new_job_posting_path

    assert_response :success
    assert_select "select[name='job_posting[locality_id]'] option[selected][value='#{localities(:pacoval).id}']"
  end

  test "create publica a vaga do usuário logado" do
    sign_in_as @owner

    assert_difference -> { @owner.job_postings.count }, 1 do
      post job_postings_path, params: valid_params
    end

    job_posting = @owner.job_postings.recent.first
    assert_redirected_to job_posting_path(job_posting)
    assert_equal localities(:pacoval), job_posting.locality
    assert job_posting.bico?
  end

  test "create inválido mostra os erros" do
    sign_in_as @owner

    assert_no_difference -> { JobPosting.count } do
      post job_postings_path, params: { job_posting: valid_params[:job_posting].merge(title: "", employment_type: "") }
    end

    assert_response :unprocessable_content
    assert_select ".alert-danger"
    assert_select "select.is-invalid[name='job_posting[employment_type]']"
  end

  test "o dono edita e atualiza" do
    sign_in_as @owner

    get edit_job_posting_path(@job_posting)
    assert_response :success

    patch job_posting_path(@job_posting), params: { job_posting: { title: "Servente de obra" } }
    assert_redirected_to job_posting_path(@job_posting)
    assert_equal "Servente de obra", @job_posting.reload.title
  end

  test "update inválido devolve 422" do
    sign_in_as @owner

    patch job_posting_path(@job_posting), params: { job_posting: { description: "" } }

    assert_response :unprocessable_content
  end

  test "o dono apaga" do
    sign_in_as @owner

    assert_difference -> { JobPosting.count }, -1 do
      delete job_posting_path(@job_posting)
    end

    assert_redirected_to root_path
    assert_response :see_other
  end

  test "quem não é dono não edita, atualiza nem apaga" do
    sign_in_as users(:joao)

    get edit_job_posting_path(@job_posting)
    assert_response :not_found

    patch job_posting_path(@job_posting), params: { job_posting: { title: "Outro" } }
    assert_response :not_found

    assert_no_difference -> { JobPosting.count } do
      delete job_posting_path(@job_posting)
    end
    assert_response :not_found
    assert_equal "Ajudante de pedreiro", @job_posting.reload.title
  end

  test "limita a publicação a 5 vagas por hora e mantém o que foi digitado" do
    sign_in_as @owner

    with_rate_limit_counting do
      assert_difference -> { JobPosting.count }, 5 do
        6.times { post job_postings_path, params: valid_params }
      end
    end

    assert_response :too_many_requests
    assert_select ".alert-danger", /muitas vagas em pouco tempo/
    assert_select "input[name='job_posting[title]'][value='Diarista']"
  end

  test "vaga de conta suspensa dá 404, menos para o admin" do
    job_posting = job_postings(:eletricista)

    get job_posting_path(job_posting)
    assert_response :not_found

    sign_in_as users(:carla)
    get job_posting_path(job_posting)
    assert_response :success
  end

  test "o dono não vê candidatos de contas suspensas" do
    job_posting = job_postings(:pedreiro)
    users(:ana).update_columns(suspended_at: Time.current)
    sign_in_as @owner

    get job_posting_path(job_posting)

    assert_select ".list-group-item", 1
    assert_select ".list-group-item", text: /Ana Costa/, count: 0
  end

  test "o admin vê o aviso de autor suspenso, sem botão de candidatura" do
    job_posting = job_postings(:eletricista)
    sign_in_as users(:carla)

    get job_posting_path(job_posting)

    assert_select ".alert-warning", /conta do autor está suspensa/
    assert_select "form[action='#{job_posting_job_application_path(job_posting)}']", count: 0
  end
end
