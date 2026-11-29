require "test_helper"

class JobPostingsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = users(:maria)
    @job_posting = job_postings(:pedreiro)
  end

  def valid_params
    { job_posting: { title: "Diarista", description: "Limpeza às sextas.", category_id: categories(:outros).id,
                     locality_id: localities(:pacoval).id, employment_type: "bico", work_mode: "presencial",
                     salary: "R$ 100" } }
  end

  test "index lista as vagas abertas sem login, a mais nova primeiro" do
    get job_postings_path

    assert_response :success
    assert_select "h1", /Vagas/
    assert_select "body", /2 vagas encontradas/
    assert_select ".list-group-item > a", 2
    assert_select ".list-group-item:first-child > a", "Cozinheira para restaurante"
    assert_select ".list-group-item:last-child", /Ajudante de pedreiro.*2 candidaturas/m
    assert_select "a", text: job_postings(:eletricista).title, count: 0
    assert_select "a", text: "Limpar", count: 0
  end

  test "index busca e filtra, mantendo os valores no formulário" do
    JobPosting.refresh_search_vectors

    get job_postings_path(q: "obra", category: "construcao", employment_type: "diaria")

    assert_select ".list-group-item > a", 1
    assert_select ".list-group-item > a", "Ajudante de pedreiro"
    assert_select "input[name=q][value=obra]"
    assert_select "select[name=category] option[selected][value=construcao]"
    assert_select "a[href=?]", job_postings_path, text: "Limpar"
  end

  test "index mostra encerradas e vencidas com a situação" do
    get job_postings_path(status: "finished")

    assert_select ".list-group-item", 2
    assert_select ".list-group-item", /Babá para as tardes.*Encerrada/m
    assert_select ".list-group-item", /Pescador para a safra.*Prazo vencido/m
  end

  test "index sem resultado avisa que nada bate com os filtros" do
    get job_postings_path(work_mode: "remoto")

    assert_select ".list-group-item", 0
    assert_select ".card", /Nenhuma vaga encontrada com esses filtros/
  end

  test "index pagina de 20 em 20 mantendo os filtros" do
    create_job_postings(20)

    get job_postings_path(category: "construcao")

    assert_select ".list-group-item", 20
    assert_select "body", /21 vagas encontradas/
    assert_select "nav.pagy-bootstrap li.next a[href=?]", job_postings_path(category: "construcao", page: 2)
  end

  def structured_data
    JSON.parse(css_select('script[type="application/ld+json"]').sole.text)
  end

  test "show usa a URL com slug e manda só o id ou slug velho para ela com 301" do
    assert_equal "/vagas/#{@job_posting.id}-ajudante-de-pedreiro", job_posting_path(@job_posting)

    get "/vagas/#{@job_posting.id}"
    assert_redirected_to job_posting_path(@job_posting)
    assert_response :moved_permanently
    assert_includes response.headers["Cache-Control"], "no-store"

    get "/vagas/#{@job_posting.id}-titulo-antigo?ref=x"
    assert_redirected_to job_posting_path(@job_posting, ref: "x")

    get job_posting_path(@job_posting)
    assert_response :success
  end

  test "show tem canonical, description, Open Graph e JSON-LD da vaga aberta" do
    get job_posting_path(@job_posting)

    url = job_posting_url(@job_posting)
    assert_select "link[rel=canonical][href=?]", url
    assert_select "meta[name=description][content=?]", "Obra na rua principal, de segunda a sexta."
    assert_select "meta[property='og:url'][content=?]", url
    assert_select "meta[property='og:title'][content=?]", "Ajudante de pedreiro em Prainha/PA"
    assert_select "meta[property='og:description'][content=?]", "Diária · Obra na rua principal, de segunda a sexta."
    assert_select "meta[property='og:image'][content^='http'][content*='trampatudo-compartilhamento']"
    assert_select "meta[name=robots]", 0

    data = structured_data
    assert_equal "JobPosting", data["@type"]
    assert_equal "Ajudante de pedreiro", data["title"]
    assert_equal "PER_DIEM", data["employmentType"]
    assert_equal @job_posting.deadline_on.in_time_zone.end_of_day.iso8601, data["validThrough"]
    assert_equal @owner.name, data.dig("hiringOrganization", "name")
    assert_equal "PA", data.dig("jobLocation", "address", "addressRegion")
    assert_nil data["jobLocationType"]
  end

  test "og:title de vaga em comunidade traz a localidade antes do município" do
    get job_posting_path(job_postings(:cozinheira))

    assert_select "meta[property='og:title'][content=?]", "Cozinheira para restaurante em Pacoval, Prainha/PA"
  end

  test "vaga remota marca TELECOMMUTE" do
    @job_posting.update!(work_mode: :remoto)

    get job_posting_path(@job_posting)

    assert_equal "TELECOMMUTE", structured_data["jobLocationType"]
  end

  test "vaga encerrada ou vencida fica sem JSON-LD e com noindex" do
    %i[ encerrada vencida ].each do |name|
      get job_posting_path(job_postings(name))

      assert_response :success
      assert_select 'script[type="application/ld+json"]', 0
      assert_select "meta[name=robots][content=noindex]"
    end
  end

  test "título com </script> não fecha a tag do JSON-LD" do
    @job_posting.update!(title: "Vaga </script><script>alert(1)</script>")

    get job_posting_path(@job_posting)

    assert_equal "Vaga </script><script>alert(1)</script>", structured_data["title"]
    assert_select "script", text: "alert(1)", count: 0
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
    assert_select "p", /o autor da vaga poderá ligar ou mandar WhatsApp/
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

  test "o dono vê os botões de contato fora do Turbo e as tentativas" do
    joao = job_applications(:joao_pedreiro)
    joao.update_columns(contact_attempts_count: 2, last_contact_attempt_at: 3.hours.ago)
    sign_in_as @owner

    get job_posting_path(@job_posting)

    %w[ phone whatsapp ].each do |channel|
      assert_select "form[data-turbo='false'][action=?]", contact_job_application_path(joao, channel:)
    end
    assert_select ".list-group-item:first-child", /2 tentativas de contato · a última há aproximadamente 3 horas/
    assert_select ".list-group-item:last-child", text: /tentativa/, count: 0
    assert_select "form[action=?] button[formtarget='_blank']", contact_job_application_path(joao, channel: "whatsapp")
    assert_select "form[action=?] button[formtarget]", contact_job_application_path(joao, channel: "phone"), 0
  end

  test "candidato sem celular aparece sem os botões de contato" do
    users(:joao).update_columns(phone: nil)
    sign_in_as @owner

    get job_posting_path(@job_posting)

    assert_select ".list-group-item:first-child", /Sem celular cadastrado/
    assert_select "form[action=?]", contact_job_application_path(job_applications(:joao_pedreiro), channel: "phone"), 0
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
    assert_equal categories(:outros), job_posting.category
    assert job_posting.bico?
  end

  test "depois de publicar, a página da vaga traz o convite para ativar o push" do
    sign_in_as @owner

    post job_postings_path, params: valid_params
    follow_redirect!

    assert_select "[data-controller=push-invite][hidden]"
    get job_posting_path(@owner.job_postings.recent.first)
    assert_select "[data-controller=push-invite]", 0
  end

  test "update troca a categoria" do
    sign_in_as @owner

    patch job_posting_path(@job_posting), params: { job_posting: { category_id: categories(:outros).id } }

    assert_equal categories(:outros), @job_posting.reload.category
  end

  test "new traz o select de categoria" do
    sign_in_as @owner

    get new_job_posting_path

    assert_select "select[name='job_posting[category_id]'][required] option", Category.count + 1
  end

  test "show mostra a categoria com link para a página dela" do
    get job_posting_path(@job_posting)

    assert_select "a[href='#{category_path(categories(:construcao))}'] .badge", /Construção/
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
    assert_equal "Servente de obra", @job_posting.reload.title
    assert_redirected_to job_posting_path(@job_posting)
  end

  test "update inválido devolve 422" do
    sign_in_as @owner

    patch job_posting_path(@job_posting), params: { job_posting: { description: "" } }

    assert_response :unprocessable_content
  end

  test "o dono apaga a vaga sem candidatos" do
    sign_in_as @owner
    @job_posting.job_applications.delete_all

    get job_posting_path(@job_posting)
    assert_select "[data-form-action=?]", job_posting_path(@job_posting)
    assert_difference -> { JobPosting.count }, -1 do
      delete job_posting_path(@job_posting)
    end

    assert_redirected_to root_path
    assert_response :see_other
  end

  test "o dono não apaga a vaga que já tem candidatos" do
    sign_in_as @owner

    get job_posting_path(@job_posting)
    assert_select "[data-form-action=?]", job_posting_path(@job_posting), count: 0
    assert_select ".job-posting-undeletable", /já recebeu candidatura/
    assert_no_changes -> { [ JobPosting.count, JobApplication.count ] } do
      delete job_posting_path(@job_posting)
    end

    assert_redirected_to job_posting_path(@job_posting)
    assert_response :see_other
    assert_equal "A vaga já recebeu candidaturas e não pode ser excluída. Para tirá-la da lista, encerre a vaga.", flash[:alert]

    @job_posting.close!
    delete job_posting_path(@job_posting)
    assert_equal "A vaga já recebeu candidaturas e não pode ser excluída.", flash[:alert]
  end

  test "candidatura de conta suspensa também trava a exclusão" do
    sign_in_as @owner
    @job_posting.job_applications.where.not(user: users(:joao)).delete_all
    users(:joao).suspend!

    assert_no_difference -> { JobPosting.count } do
      delete job_posting_path(@job_posting)
    end
  end

  test "o dono não apaga a vaga encerrada pela moderação, e as denúncias ficam" do
    sign_in_as @owner
    @job_posting.job_applications.delete_all
    @job_posting.close_by_admin!(reason: "spam")

    assert_no_changes -> { [ JobPosting.count, Report.count ] } do
      delete job_posting_path(@job_posting)
    end

    assert_redirected_to job_posting_path(@job_posting)
    assert_equal "A vaga foi encerrada pela moderação e não pode ser excluída.", flash[:alert]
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

  test "create grava o prazo escolhido" do
    sign_in_as @owner

    post job_postings_path, params: { job_posting: valid_params[:job_posting].merge(deadline_on: Date.current + 10) }

    assert_equal Date.current + 10, @owner.job_postings.recent.first.deadline_on
  end

  test "create com prazo acima de 60 dias mostra o erro" do
    sign_in_as @owner

    assert_no_difference -> { JobPosting.count } do
      post job_postings_path, params: { job_posting: valid_params[:job_posting].merge(deadline_on: Date.current + 61) }
    end

    assert_response :unprocessable_content
    assert_select ".alert-danger", /Prazo pode ser no máximo 60 dias/
    assert_select "input.is-invalid[name='job_posting[deadline_on]']"
  end

  test "new vem com o prazo padrão e os limites no campo" do
    sign_in_as @owner

    get new_job_posting_path

    assert_select "input[type=date][name='job_posting[deadline_on]'][value='#{Date.current + 30}']" \
                  "[min='#{Date.current}'][max='#{Date.current + 60}']"
  end

  test "o dono encerra a vaga" do
    sign_in_as @owner

    patch close_job_posting_path(@job_posting)

    assert_redirected_to job_posting_path(@job_posting)
    assert_response :see_other
    assert_equal "Vaga encerrada.", flash[:notice]
    assert @job_posting.reload.closed?
    assert_enqueued_with job: NotifyApplicantsOfClosureJob, args: [ @job_posting ]
  end

  test "encerrar e renovar em laço avisa os candidatos uma vez por prazo" do
    sign_in_as @owner

    3.times do
      patch close_job_posting_path(@job_posting)
      patch renew_job_posting_path(@job_posting)
    end

    # O primeiro renovar muda o prazo; os seguintes, no mesmo dia, o mantêm.
    assert_enqueued_jobs 2, only: NotifyApplicantsOfClosureJob
  end

  test "encerrar de novo não avisa os candidatos de novo" do
    sign_in_as users(:maria)

    patch close_job_posting_path(job_postings(:encerrada))

    assert_redirected_to job_posting_path(job_postings(:encerrada))
    assert_no_enqueued_jobs only: NotifyApplicantsOfClosureJob
  end

  test "encerrar a vaga que venceu ontem, antes do job diário, avisa os candidatos" do
    sign_in_as users(:joao)

    patch close_job_posting_path(job_postings(:vencida))

    assert_enqueued_with job: NotifyApplicantsOfClosureJob, args: [ job_postings(:vencida) ]
  end

  test "encerrar a vaga vencida há muito tempo não avisa os candidatos" do
    sign_in_as users(:joao)
    job_postings(:vencida).update_columns(deadline_on: Date.current - JobPosting::EXPIRATION_NOTICE_WINDOW - 1)

    patch close_job_posting_path(job_postings(:vencida))

    assert job_postings(:vencida).reload.closed?
    assert_no_enqueued_jobs only: NotifyApplicantsOfClosureJob
  end

  test "encerrar a vaga vencida não repete o aviso de vencimento aos candidatos" do
    sign_in_as users(:joao)
    job_posting = job_postings(:vencida)
    job_posting.update_columns(closure_notified_for: job_posting.deadline_on)

    patch close_job_posting_path(job_posting)

    assert job_posting.reload.closed?
    assert_no_enqueued_jobs only: NotifyApplicantsOfClosureJob
  end

  test "o dono renova e reabre a vaga encerrada" do
    sign_in_as @owner
    job_posting = job_postings(:encerrada)

    patch renew_job_posting_path(job_posting)

    assert_redirected_to job_posting_path(job_posting)
    assert_match(/Prazo renovado até/, flash[:notice])
    assert job_posting.reload.open?
    assert_equal Date.current + 30, job_posting.deadline_on
  end

  test "o dono não renova a vaga encerrada pelo admin" do
    @job_posting.close_by_admin!(reason: "spam")
    sign_in_as @owner

    get job_posting_path(@job_posting)
    assert_select "form[action='#{renew_job_posting_path(@job_posting)}']", count: 0
    assert_select ".badge", text: "Encerrada pela moderação"
    assert_select ".alert", /A moderação encerrou esta vaga/

    patch renew_job_posting_path(@job_posting)
    assert_redirected_to job_posting_path(@job_posting)
    assert_equal "A vaga foi encerrada pela moderação e não pode ser reaberta nem editada.", flash[:alert]
    assert @job_posting.reload.closed_by_admin?
  end

  test "o dono da vaga moderada vê o motivo e não vê os candidatos" do
    @job_posting.close_by_admin!(reason: "golpe", note: "Pede pix adiantado.")
    sign_in_as @owner

    get job_posting_path(@job_posting)

    assert_select ".job-posting-moderated", /Motivo: Golpe ou fraude\./
    assert_select ".job-posting-moderated", /Pede pix adiantado\./
    assert_select ".card-title", text: "Candidatos", count: 0
    assert_select "form[action^='/candidaturas/']", count: 0
    assert_select "form[action=?]", close_job_posting_path(@job_posting), count: 0
    assert_select "[data-form-action]", count: 0
  end

  test "vaga encerrada pela moderação some das listas e da página pública" do
    @job_posting.close_by_admin!(reason: "spam")

    get job_postings_path(status: "all")
    assert_select ".list-group-item", text: /Ajudante de pedreiro/, count: 0

    get job_posting_path(@job_posting)
    assert_response :not_found

    sign_in_as users(:joao)
    get job_posting_path(@job_posting)
    assert_response :not_found
  end

  test "o dono não edita a vaga encerrada pela moderação" do
    @job_posting.close_by_admin!(reason: "spam")
    sign_in_as @owner

    get job_posting_path(@job_posting)
    assert_select "a[href=?]", edit_job_posting_path(@job_posting), count: 0

    get edit_job_posting_path(@job_posting)
    assert_redirected_to job_posting_path(@job_posting)

    patch job_posting_path(@job_posting), params: { job_posting: { title: "Outro título" } }
    assert_redirected_to job_posting_path(@job_posting)
    assert_equal "Ajudante de pedreiro", @job_posting.reload.title
  end

  test "o admin vê o link para o admin, e a moderação fica lá" do
    sign_in_as users(:carla)
    @job_posting.close_by_admin!(reason: "spam")

    get job_posting_path(@job_posting)

    assert_select "a[href=?]", admin_job_posting_path(@job_posting), text: /Ver no admin/
    assert_select "form[action=?]", admin_job_posting_closure_path(@job_posting), count: 0
  end

  test "o admin dono da vaga moderada não a edita nem reabre pela página pública" do
    job_posting = users(:carla).job_postings.create!(
      title: "Faxina", description: "Casa.", category: categories(:outros), locality: localities(:sede),
      employment_type: "bico", work_mode: "presencial"
    )
    job_posting.close_by_admin!(reason: "spam")
    sign_in_as users(:carla)

    get job_posting_path(job_posting)

    assert_select "a[href=?]", admin_job_posting_path(job_posting), text: /Ver no admin/
    assert_select "a[href=?]", edit_job_posting_path(job_posting), count: 0
    assert_select "form[action=?]", admin_job_posting_closure_path(job_posting), count: 0
  end

  test "quem não é admin não vê o link para o admin" do
    sign_in_as users(:joao)

    get job_posting_path(@job_posting)

    assert_select "a[href=?]", admin_job_posting_path(@job_posting), count: 0
  end

  test "visitante e quem não é dono veem o link de denunciar" do
    get job_posting_path(@job_posting)
    assert_select ".job-posting-report a[href=?]", new_job_posting_report_path(@job_posting)

    sign_in_as users(:lucas)
    get job_posting_path(@job_posting)
    assert_select ".job-posting-report a[href=?]", new_job_posting_report_path(@job_posting)
  end

  test "quem já denunciou vê a data, sem o link" do
    sign_in_as users(:joao)

    get job_posting_path(@job_posting)

    assert_select ".job-posting-report", /Você denunciou esta vaga em/
    assert_select ".job-posting-report a", count: 0
  end

  test "o dono e o admin não veem o link de denunciar" do
    sign_in_as @owner
    get job_posting_path(@job_posting)
    assert_select ".job-posting-report", count: 0

    sign_in_as users(:carla)
    get job_posting_path(@job_posting)
    assert_select ".job-posting-report", count: 0
  end

  test "quem não é dono não encerra nem renova" do
    sign_in_as users(:joao)

    patch close_job_posting_path(@job_posting)
    assert_response :not_found
    patch renew_job_posting_path(job_postings(:encerrada))
    assert_response :not_found

    assert_not @job_posting.reload.closed?
    assert job_postings(:encerrada).reload.closed?
  end

  test "encerrar e renovar exigem login" do
    patch close_job_posting_path(@job_posting)

    assert_redirected_to new_session_path
    assert_not @job_posting.reload.closed?
  end

  test "o dono vê encerrar na vaga aberta e renovar na encerrada" do
    sign_in_as @owner

    get job_posting_path(@job_posting)
    assert_select "form[action='#{close_job_posting_path(@job_posting)}']"
    assert_select ".badge", /Aberta até/

    get job_posting_path(job_postings(:encerrada))
    assert_select "form[action='#{close_job_posting_path(job_postings(:encerrada))}']", 0
    assert_select "form[action='#{renew_job_posting_path(job_postings(:encerrada))}']"
    assert_select ".badge", "Encerrada"
  end

  test "vaga fechada é pública, com o selo e sem botão de candidatura" do
    sign_in_as users(:ana)

    get job_posting_path(job_postings(:vencida))

    assert_response :success
    assert_select ".badge", "Prazo vencido"
    assert_select ".alert", /Esta vaga não recebe mais candidaturas/
    assert_select "form[action='#{job_posting_job_application_path(job_postings(:vencida))}']", 0
    assert_select "form[action='#{renew_job_posting_path(job_postings(:vencida))}']", 0
  end

  test "candidato de vaga encerrada ainda vê a candidatura e pode retirar" do
    @job_posting.close!
    sign_in_as users(:joao)

    get job_posting_path(@job_posting)

    assert_select ".alert", /Você se candidatou/
    assert_select "form[action='#{job_posting_job_application_path(@job_posting)}'] input[value=delete]"
  end

  test "renovar não encurta prazo mais longo que o padrão" do
    sign_in_as @owner
    @job_posting.update!(deadline_on: Date.current + 50)

    patch renew_job_posting_path(@job_posting)

    assert_redirected_to job_posting_path(@job_posting)
    assert_match(/já tem prazo até/, flash[:alert])
    assert_equal Date.current + 50, @job_posting.reload.deadline_on
  end

  test "edit de vaga vencida aceita o prazo gravado no campo" do
    sign_in_as users(:joao)
    job_posting = job_postings(:vencida)

    get edit_job_posting_path(job_posting)

    assert_select "input[name='job_posting[deadline_on]'][min='#{job_posting.deadline_on}']"
  end

  test "atualiza o título de vaga vencida sem mexer no prazo" do
    sign_in_as users(:joao)
    job_posting = job_postings(:vencida)

    patch job_posting_path(job_posting), params: { job_posting: { title: "Pescador experiente",
                                                                  deadline_on: job_posting.deadline_on } }

    assert_equal "Pescador experiente", job_posting.reload.title
    assert_redirected_to job_posting_path(job_posting)
  end
end
