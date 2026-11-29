---
type: Feature
title: Painel de admin
description: Namespace /admin, invisível (404) para quem não é admin, com layout próprio (sidebar), home de resumos e tela da vaga com dados internos, para listar, buscar e filtrar vagas e contas, encerrar, reabrir e remover vagas, gerenciar categorias e tratar a fila de denúncias e suspender ou reativar contas.
resource: ../../app/controllers/admin/base_controller.rb
tags: [abuso]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T21:00:00Z
sources:
  - resource: ../../app/controllers/admin/
  - resource: ../../app/models/admin/dashboard.rb
  - resource: ../../app/views/layouts/admin.html.haml
  - resource: ../../lib/tasks/admin.rake
---

# Visão geral

Todo controller do painel herda de `Admin::BaseController`, que levanta `RoutingError` (404) para quem não está logado ou não é admin: o painel não se revela. O link "Admin" aparece no menu do usuário só para admins e abre a home do painel.

# Layout

O `Admin::BaseController` usa `layout "admin"` (`app/views/layouts/admin.html.haml`), separado do público: barra do topo com a marca e o badge "Admin", o menu de tema e o menu do usuário (os mesmos partials `layouts/_color_mode_menu` e `layouts/_user_menu` do site), e a sidebar `admin/shared/_sidebar`. O `<head>` é o partial `layouts/_head`, comum aos dois layouts. Não há navegação inferior, rodapé público nem alerta de perfil pendente.

- A sidebar é um `offcanvas-md` do Bootstrap: fixa à esquerda do `md` para cima e, no celular, gaveta aberta pelo botão do topo.
- Itens: Início, Vagas, Denúncias, Usuários, Categorias, Auditoria, Erros e "Voltar ao site". O item ativo sai do `controller_name` (`admin_sidebar_link`, em `AdminHelper`): a tela da vaga marca "Vagas".
- "Denúncias" mostra o badge com o número de vagas na fila (`admin_pending_reports_count`).
- "Erros" mostra o badge com os erros ainda abertos (`admin_unresolved_errors_count`) e leva à [tela de erros](#erros), que tem layout próprio.
- Cada tela tem o próprio `ui.page_header` (título "Vagas", "Usuários"...), e a aba do navegador termina em "· Admin".
- Estilos em `parts/_admin.scss`.

# Home

`/admin` (`Admin::DashboardController#show`) mostra os números de `Admin::Dashboard` (`app/models/admin/dashboard.rb`), um objeto só de leitura que tira cada grupo numa consulta (`COUNT(*) FILTER (WHERE ...)`):

- **Pendências** (só aparece quando há): vagas na fila de denúncias, com link para ela, e contas ativas sem e-mail confirmado.
- **Vagas**: abertas, encerradas (com quantas pela moderação), vencidas e categorias. **Pessoas**: contas ativas e suspensas, candidaturas e denúncias pendentes. Cada número é um `ui.stat`, com link para a lista filtrada quando ela existe (encerradas e vencidas não têm: o filtro `finished` junta as duas), e as vagas, contas e candidaturas mostram quantas entraram nos últimos 7 e 30 dias.
- **Últimas vagas** e **últimas contas** (5 de cada), com link para a tela da vaga no admin e o badge de conta admin, suspensa ou sem e-mail confirmado.

# Tela da vaga

`/admin/vagas/:id` (`Admin::JobPostingsController#show`) é a página da vaga para a moderação, com o que o público não vê. Abre qualquer vaga, inclusive de conta suspensa (com alerta) ou encerrada pela moderação. Os títulos de vaga no admin (lista, fila de denúncias, home) levam para ela.

- Ações: "Página pública", "Encerrar"/"Reabrir" e "Remover". Remover daqui manda `from=show` e volta para `/admin/vagas`, porque voltar à página apagada daria 404.
- **Vaga**: situação, categoria (link para a lista filtrada), localidade, tipo, modalidade, salário e descrição.
- **Datas**: criada, atualizada, prazo, quando foi encerrada e por quem (autor ou moderação), o motivo e a observação da moderação, número de candidaturas.
- **Autor**: e-mail (confirmado ou não), celular, localidade, cadastro, estado da conta, link "N vagas" para `/admin/vagas?user_id=` e o botão de suspender ou reativar.
- **Candidatos**: todos, inclusive de contas suspensas (com badge), com e-mail, celular, localidade, data e as tentativas de contato do autor (`contact_attempts_count`, `last_contact_attempt_at`).
- **Denúncias**: pendentes, com "Resolver" e "Descartar" (`admin_report_review_buttons`, o mesmo da fila); as pendentes de contas suspensas, num grupo à parte e sem ação (fora da fila, como em `Report.queued`); e revisadas, com o resultado e a data.
- **Histórico da moderação**: os eventos da [trilha de auditoria](auditoria.md) daquela vaga (quem encerrou, reabriu ou revisou as denúncias, e quando).

A página pública da vaga não tem mais botão de moderação: para o admin, mostra só "Ver no admin".

# Papel de admin

Não há tela para dar ou tirar o papel. O primeiro admin nasce pela rake task:

```sh
bin/rails "admin:promover[email]"   # admin: true
bin/rails "admin:rebaixar[email]"   # admin: false
```

# Telas

| Rota | O que faz |
|---|---|
| `/admin` | [home](#home) com os resumos |
| `/admin/vagas/:id` | [tela da vaga](#tela-da-vaga) no admin |
| `/admin/vagas` | lista as vagas, mais recentes primeiro e 20 por página ([paginação](../componentes-ui.md)), inclusive as de contas suspensas, com a situação (badge) e o botão de remover; remover volta para a mesma página. Tem a busca e os filtros da lista pública (ver abaixo) |
| `DELETE /admin/vagas/:id` | apaga a [vaga](../dominio/vaga.md) e as candidaturas dela |
| `POST`/`DELETE /admin/vagas/:id/encerramento` | encerra ou reabre a vaga ([abaixo](#encerrar-vaga)) |
| `/admin/denuncias?tab=` | fila de [denúncias](#denúncias): pendentes (padrão) ou `revisadas` |
| `POST /admin/vagas/:id/denuncias/revisao?outcome=` | resolve ou descarta as denúncias pendentes da vaga |
| `/admin/categorias` (`admin/categories`, sem `show`; `nova`, `:slug/editar`) | lista, cria, edita e remove [categorias](#categorias) |
| `/admin/usuarios?q=&state=` | lista as contas, mais recentes primeiro e 20 por página (o link de página mantém os parâmetros), com busca por nome ou e-mail (`User.search`) e filtro de estado: `active`, `suspended` ou `admin` (scopes `active`, `suspended`, `admins`; valor fora da lista mostra todas). Cada conta mostra quantas vagas tem, com link para `/admin/vagas?user_id=` |
| `/admin/auditoria` | [trilha de auditoria](auditoria.md): quem fez o quê e quando, só leitura |
| `POST /admin/usuarios/:id/suspensao` | suspende a conta |
| `DELETE /admin/usuarios/:id/suspensao` | reativa a conta |

# Busca e filtros de vagas

`/admin/vagas` usa `JobPosting::AdminFilter`, subclasse do `JobPosting::Filter` da [vaga](../dominio/vaga.md#busca-e-filtros) (o mesmo partial `job_postings/_filter_form`), com duas diferenças:

- a situação padrão é `all` (o admin modera também as encerradas e vencidas), via `#default_status`;
- o filtro `user_id` (autor), que chega pelo link da lista de contas. Com ele, a tela mostra "Vagas de Fulano", um link para tirar só o autor, e o form o mantém num campo oculto. Autor inexistente é ignorado.

O escopo base é `JobPosting.all`: aparecem as vagas de contas suspensas.

Suspender e reativar voltam para a página de onde o admin veio (`redirect_back_or_to`), mantendo a busca.

# Encerrar vaga

`Admin::JobPostingClosuresController` (`/admin/vagas/:id/encerramento`) é a moderação branda: a vaga sai das listas e não recebe candidaturas, mas o histórico fica (remover apaga as candidaturas).

- "Encerrar" abre um modal (partial `admin/job_postings/_closure_modal`, um por vaga, em `content_for :modals`) com o **motivo**, obrigatório e da mesma lista da [denúncia](../dominio/denuncia.md) (`Report::REASONS`), e uma **observação** opcional (até 500 caracteres). O dono vê os dois na página da vaga, no e-mail e no push.
- `POST` chama `close_by_admin!(reason:, note:)`; sem motivo válido, volta com alert e não encerra. Vale também para vaga vencida ou já encerrada pelo dono, que passa a ser da moderação. Encerrar de novo uma vaga já encerrada pela moderação não muda o motivo nem avisa de novo.
- Com denúncias pendentes (na fila ou na [tela da vaga](#tela-da-vaga)), o modal marca o motivo mais denunciado, mostra a contagem de cada motivo e manda o `until_id` da denúncia pendente mais nova: o encerramento resolve essas denúncias na mesma transação (`Report.review!`, evento `reports.resolve`).
- `DELETE` chama `reopen!`, só quando `closed_by_admin?`; senão, alert. O prazo não muda.
- A vaga sai de `JobPosting.visible`: some das listas públicas (inclusive `/vagas?status=all`) e dá 404 para quem não é dono nem admin.
- O dono não reabre nem edita: "Renovar prazo" e "Editar" somem, e `renew`, `edit` e `update` recusam (ver [vaga](../dominio/vaga.md#prazo-e-estado)). Ele também perde os candidatos: a página não mostra a lista, e o contato (`JobApplicationContactsController`) volta para a vaga com alert.
- `DELETE` (reabrir) limpa o motivo e a observação.
- O botão "Encerrar"/"Reabrir" (`admin_job_posting_closure_button`, em `AdminHelper`) aparece na lista `/admin/vagas`, na fila de denúncias e na [tela da vaga](#tela-da-vaga) do admin; volta para a página de onde o admin veio. A página pública não tem o botão, nem para o admin dono da vaga.

# Denúncias

A fila de [denúncias](../dominio/denuncia.md) fica em `Admin::ReportsController`. O item "Denúncias" da sidebar mostra um badge com o número de vagas com denúncia pendente. A fila e o badge usam `Report.queued`, que deixa de fora as denúncias de contas suspensas.

- **Pendentes:**
  - uma linha por vaga, as mais denunciadas primeiro e, no empate, a denunciada há mais tempo. A consulta agrupa (`group(:id)` com `COUNT` e `MIN(created_at)`), então o total do `pagy` vem à parte (`count:`);
  - cada linha mostra a situação da vaga, o autor (link para as vagas dele no admin), as denúncias (motivo, detalhe, quem e quando) e as ações:
    - "Resolver" (a denúncia procede) e "Descartar" (sem procedência), que valem para todas as pendentes da vaga na fila, sem as de contas suspensas (`Admin::ReportReviewsController`, `Report.review!`). O botão leva o `until_id` da denúncia mais nova da linha, e a que chegar depois fica pendente;
    - "Encerrar"/"Reabrir", "Suspender autor"/"Reativar autor" e "Remover vaga", os mesmos botões das outras telas (`AdminHelper`).
- **Revisadas:** uma linha por denúncia, as revisadas há menos tempo primeiro, com o badge Resolvida ou Descartada.
- Encerrar pelo modal resolve as denúncias pendentes que o admin viu (ver [encerrar vaga](#encerrar-vaga)). Suspender não resolve sozinho: depois, o admin clica em "Resolver". Remover a vaga apaga as denúncias dela, e ela some da fila.

# Categorias

`Admin::CategoriesController` é o CRUD de [categoria](../dominio/categoria.md), achada pelo slug (`find_by!(slug:)`).

- A lista segue `Category.ordered` (a ordem da home) e mostra posição, URL e quantas vagas cada uma tem (todas, inclusive encerradas), com link para `/admin/vagas?category=slug`.
- O form tem nome, slug (em branco, sai do nome; mudar quebra os links antigos de `/categorias/:slug` e `/vagas?category=`) e posição.
- Remover só aparece para categoria sem vaga. A trava real é o `restrict_with_error`: com vaga, o `destroy` volta com alert.

# Erros

`/admin/erros` é a tela da gem `solid_errors`, que grava no banco as exceções não tratadas de requisição e de job (pelo error reporter do Rails) e junta as repetidas num erro só, com uma ocorrência por vez que acontece.

- **Acesso:** a engine é montada em `config/routes.rb` e o controller dela herda do `Admin::BaseController` (`config.solid_errors.base_controller_class`, em `config/application.rb`): quem não é admin recebe 404. Sem essa linha a gem deixa a tela aberta.
- **Tela:** lista de abertos e resolvidos, detalhe com o backtrace, "Resolve" e apagar o resolvido. É em inglês, com visual da própria gem; o `<style>` e o `<script>` inline dela levam o nonce da [CSP](../infraestrutura/frontend.md#content-security-policy). O tempo abreviado ("1min") vem de `datetime.distance_in_words.short` no `pt-BR.yml`.
- **O que é gravado:** classe, mensagem, backtrace e o contexto (`Controller#action`, ou classe, id e fila do job). Parâmetros do pedido e argumentos de job ficam de fora (`record_params` e `record_arguments` desligados), e a gem não grava IP nem navegador. A mensagem da exceção pode conter dado do registro envolvido.
- **Não é gravado:** 404 e pedidos malformados (`RecordNotFound`, `RoutingError`, `BadRequest`, token CSRF inválido e outros da lista fixa da gem).
- **Limpeza:** ocorrências de erro resolvido saem depois de 30 dias (`destroy_after`); erro aberto fica até alguém resolver. A gem só faz essa faxina a cada 100 ocorrências gravadas, então em production o `ClearResolvedErrorsJob` (`config/recurring.yml`) repete a mesma regra todo dia.
- **Limite conhecido:** as tabelas ficam no banco principal, na mesma conexão do pedido. Erro reportado dentro de uma transação que depois é desfeita some junto com ela; a gem sugere um banco separado por isso.
- **Aviso por e-mail:** só em production e só com `TT_ERRORS_EMAIL_TO` definido ([configuração](../infraestrutura/configuracao.md)); avisa em erro novo ou reaberto, não a cada ocorrência.
- **Tabelas:** `solid_errors` e `solid_errors_occurrences`, no banco principal (a gem sugere um banco separado; a migration copia o schema dela).
- Teste: `test/integration/solid_errors_test.rb`.

# Efeitos da suspensão

- Bloqueia o login e apaga as sessões abertas (ver [usuário](../dominio/usuario.md#suspensão) e [autenticação](autenticacao.md)).
- Esconde as vagas e as candidaturas da conta (scopes `visible`). As vagas dão 404 para os outros; o admin ainda abre a página e vê o alerta de conta suspensa.
- Não apaga nada: reativar devolve tudo como estava.
- Admin não pode ser suspenso pelo painel: a lista não mostra o botão e o `Admin::SuspensionsController` recusa. A trava está só no controller; `User#suspend!` não confere o papel.

Ainda não há log de ações de admin: estão nas etapas seguintes do [plano](../plano.md).
