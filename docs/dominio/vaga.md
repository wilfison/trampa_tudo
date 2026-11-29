---
type: Model
title: Vaga (JobPosting)
description: Vaga publicada por um usuário numa localidade, com tipo de contratação, modalidade e prazo; listada na home enquanto aberta, buscável e filtrável em /vagas, e editável, encerrável e renovável só pelo dono.
resource: ../../app/models/job_posting.rb
tags: [vagas, localizacao]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T21:00:00Z
sources:
  - resource: ../../app/models/job_posting.rb
  - resource: ../../app/controllers/job_postings_controller.rb
  - resource: ../../app/controllers/home_controller.rb
  - resource: ../../app/helpers/job_postings_helper.rb
  - resource: ../../app/controllers/my_job_postings_controller.rb
  - resource: ../../app/models/job_posting/filter.rb
  - resource: ../../app/views/job_postings/_seo.html.haml
  - resource: ../../db/migrate/20261125160000_add_search_to_job_postings.rb
---

# Visão geral

O nome `JobPosting` (e não `Job`) evita confusão com `ApplicationJob` do Active Job. A vaga pertence a um [usuário](usuario.md), a uma [categoria](categoria.md) e a uma [localidade](localizacao.md); o município vem por `delegate :municipality, to: :locality`.

# Schema

| Coluna | Tipo | Regra |
|---|---|---|
| `title` | string | obrigatório, até 120, `squish` |
| `description` | text | obrigatório, até 5000, `strip` |
| `user_id` | bigint | autor |
| `category_id` | bigint | [categoria](categoria.md), obrigatória; as vagas anteriores à coluna foram para "Outros" |
| `locality_id` | bigint | localidade; o formulário vem com a do autor pré-selecionada |
| `employment_type` | string | enum: `clt`, `temporario`, `freela`, `bico`, `diaria` |
| `work_mode` | string | enum: `presencial` (padrão), `remoto`, `hibrido` |
| `salary` | string | texto livre opcional, até 100; vazio vira `nil` |
| `job_applications_count` | integer | `counter_cache` das [candidaturas](candidatura.md) |
| `deadline_on` | date | obrigatório; padrão hoje + 30 (`DEFAULT_DURATION`); ao mudar, de hoje até hoje + 60 (`MAX_DURATION`) |
| `closed_at` | datetime | preenchido quando o dono ou o admin encerra |
| `closed_by_admin` | boolean | `true` quando quem encerrou foi a moderação (padrão `false`) |
| `moderation_reason` | string | motivo do encerramento pela moderação, enum com os valores de `Report::REASONS` (prefixo `moderation_`); obrigatório ao encerrar, nulo nas vagas encerradas antes dele |
| `moderation_note` | text | observação opcional da moderação, até 500 caracteres; o dono a vê |
| `deadline_reminded_for` | date | prazo para o qual saiu o lembrete de prazo acabando ([notificações](../funcionalidades/notificacoes.md#job-diário-de-prazos)) |
| `expiration_notified_for` | date | prazo para o qual o dono já recebeu o aviso de vencimento ([job diário](../funcionalidades/notificacoes.md#job-diário-de-prazos)) |
| `closure_notified_for` | date | prazo para o qual os candidatos já foram avisados do fim da vaga (vencida ou encerrada pelo dono); `closure_notice_due?` diz se o encerramento pelo dono ainda deve avisá-los |
| `search_vector` | tsvector | vetor da busca, com índice GIN; preenchido no `before_save` (ver [Busca e filtros](#busca-e-filtros)) |

Os enums guardam o valor em string, legível no banco, e usam `validate: true`: valor fora da lista vira erro de validação, não `ArgumentError`. Os rótulos em português vêm do `pt-BR.yml` (`activerecord.attributes.job_posting/employment_type.clt`), lidos pelos helpers `enum_label`, `enum_options` e `enum_select`.

Scopes: `recent` (mais novas primeiro, com índice em `created_at`), `visible` (só de autores ativos e sem `closed_by_admin`: esconde as vagas de contas suspensas e as encerradas pela moderação), `open` (`closed_at` nulo e `deadline_on` de hoje em diante, com índice parcial em `deadline_on WHERE closed_at IS NULL`), `finished` (o contrário de `open`: encerradas ou vencidas), `awaiting_deadline_reminder` e `awaiting_expiration_notice` (as do [job diário de prazos](../funcionalidades/notificacoes.md#job-diário-de-prazos)) e `search` (ver abaixo). `employment_type` e `work_mode` têm índice para os filtros.

# Prazo e estado

- `status` devolve `:open`, `:closed` (encerrada pelo dono) ou `:expired` (prazo vencido); o encerramento vence o prazo. `open?`, `closed?` e `expired?` dizem o mesmo. O selo da tela vem de `JobPostingsHelper#job_posting_status_badge`.
- A validação do intervalo do prazo só roda quando `deadline_on` muda: editar o título de uma vaga vencida não falha pelo prazo antigo.
- `close!` grava `closed_at` (mantém o de quem encerrou primeiro). `close_by_admin!(reason:, note:)` grava também `closed_by_admin`, o motivo e a observação. `renew!` limpa `closed_at` e põe o prazo em hoje + 30, então também reabre a vaga encerrada.
- Vaga encerrada pelo [admin](../funcionalidades/admin.md#encerrar-vaga) fica travada: sai de `visible` (some das listas e dá 404 na página para quem não é dono nem admin), `renewable?` dá `false`, o dono não renova nem edita nem apaga (`edit`/`update`/`renew`/`destroy` redirecionam com alert), e `close_by_admin!` mantém o `closed_at` de quando o dono já tinha encerrado. Só o admin reabre (`reopen!`, que limpa a trava, o motivo e a observação e mantém o prazo). O badge mostra "Encerrada pela moderação" e o dono vê um alerta com o motivo e a observação. Ele não vê mais os candidatos nem os contata (o `JobApplicationContactsController` recusa); "Minhas vagas" continua mostrando a contagem de candidaturas.
- `renewable?` (encerrada, mas não pelo admin, ou com prazo antes de hoje + 30) controla o botão "Renovar prazo": renovar nunca encurta um prazo mais longo.
- As vagas criadas antes da coluna ganharam, na migração, a data de criação (no fuso do app) + 30 dias.
- `Date.current` segue o fuso `Brasilia` (`config.time_zone`): a vaga vence à meia-noite de Brasília.

# Busca e filtros

- **Vetor:** `search_vector` junta o título (peso A) e a descrição (peso B), com `to_tsvector('portuguese', unaccent(...))` (expressão em `JobPosting::SEARCH_VECTOR_SQL`). O `unaccent` (extensão do PostgreSQL) não é IMMUTABLE, por isso a coluna não pode ser gerada pelo banco nem virar índice de expressão sem trocar o `schema.rb` por `structure.sql`: um `before_save` recalcula o vetor quando título ou descrição mudam.
- **Armadilha:** escrita sem callback (`update_all`, `insert_all`, fixtures) deixa o vetor velho ou nulo. `JobPosting.refresh_search_vectors` recalcula todas as vagas num `UPDATE` só; os testes que buscam em fixtures chamam no começo.
- **Consulta:** `search(term)` usa `websearch_to_tsquery('portuguese', unaccent(term))`, então aceita aspas e `-palavra`, ignora acento e maiúscula e acha pelo radical ("pedreiros" acha "pedreiro"). Ordena por `ts_rank` (título na frente) e desempata por `recent`. Termo só de stopwords ("de", "para") gera tsquery vazia, que não casaria com nada: nesse caso a busca não filtra (`numnode(...) = 0`).
- **Filtros:** `JobPosting::Filter` (ActiveModel) recebe `q`, `category` (slug), `locality_id`, `employment_type`, `work_mode` e `status` (`open`, padrão, via `#default_status`; `finished`; `all`) e encadeia só os preenchidos em `#apply(scope)`. Valor fora da lista (slug ou localidade inexistente, enum ou situação inválida) é ignorado. O termo é cortado em 100 caracteres (`QUERY_MAX_LENGTH`), porque a busca é pública e sem rate limit. Sem `q`, a ordem é `recent`. `#any?` diz se há filtro além do padrão (mostra "Limpar" e muda o texto da lista vazia). O form fica no partial `job_postings/_filter_form`, que o [admin](../funcionalidades/admin.md#busca-e-filtros-de-vagas) reusa com `JobPosting::AdminFilter`.

# Telas e regras

| Ação | Rota | Quem |
|---|---|---|
| Lista | `/` (home) e `/categorias/:slug` | qualquer um, logado ou não; só vagas `visible.open`, em seções por [categoria](categoria.md) |
| Busca e filtros | `/vagas` (`job_postings#index`) | qualquer um; vagas `visible` filtradas por `JobPosting::Filter`, abertas por padrão, 20 por página; a home tem o campo "Buscar vagas" e o botão "Todas as vagas", e a categoria tem "Filtrar" |
| Ver | `/vagas/:id-slug` | qualquer um, mesmo encerrada ou vencida; vaga de conta suspensa dá 404, exceto para admin; só o id ou slug velho dá 301 para a URL canônica |
| Publicar | `/vagas/nova` | logado com [perfil completo](../funcionalidades/perfil-completo.md), até 5 por hora ([limites](../funcionalidades/limites-de-uso.md)) |
| Editar e excluir | `/vagas/:id/editar`, `DELETE /vagas/:id` | só o dono: a busca é em `Current.user.job_postings`, e vaga de outro dá 404 |
| Encerrar e renovar | `PATCH /vagas/:id/encerrar`, `PATCH /vagas/:id/renovar` | só o dono, como editar; os dois pedem confirmação |
| Minhas vagas | `/minhas-vagas` | logado; todas as vagas do usuário, com o selo de estado e o número de candidaturas |

- A home mostra uma seção por [categoria](categoria.md), com as 5 vagas mais recentes de cada (`HomeController::SECTION_LIMIT`); `/vagas`, a página da categoria e "Minhas vagas" paginam de 20 em 20 (`ui.pagination`). Cada vaga sai em estilo fórum (partial `job_postings/_list_item`): título, localidade, tipo, autor, número de candidaturas e data relativa; vaga encerrada ou vencida (só em `/vagas`) ganha o selo de estado.
- O número de candidaturas das listas é contado com `JobApplication.visible` agrupado por vaga, e não pelo `job_applications_count`, porque o counter cache inclui as candidaturas de contas suspensas.
- Na página da vaga, o dono vê a lista de candidatos (nome, localidade e bio); os outros logados veem "Candidatar-se" ou, se já se candidataram, a data e "Retirar candidatura". Em vaga encerrada ou vencida, quem não se candidatou vê "Esta vaga não recebe mais candidaturas." no lugar do botão. Quem não está logado vê "Entre para se candidatar", que leva ao login e volta à vaga. Se o autor está suspenso, nenhum botão aparece (só o admin chega à página, e vê o alerta). O admin vê "Ver no admin", que leva à [tela da vaga no admin](../funcionalidades/admin.md#tela-da-vaga), onde ficam as ações de moderação.
- **Travas da exclusão** (`deletable_by_owner?`): o dono não apaga a vaga encerrada pela moderação (as denúncias sumiriam junto) nem a que já tem candidatura, inclusive de conta suspensa; o caminho é encerrar. O botão some nesses casos, a página explica o motivo ao dono, e o `DELETE` de uma aba antiga volta à vaga com alerta. A checagem e a exclusão rodam com a linha travada (`with_lock`), para uma candidatura não entrar no meio. O admin remove qualquer vaga, e excluir a conta ainda apaga todas as vagas da pessoa ([LGPD](../funcionalidades/lgpd.md#exclusão-da-conta)).
- Excluir a vaga apaga as candidaturas num DELETE só (`dependent: :delete_all`: com `:destroy`, excluir uma conta com várias vagas dava N+1; `JobApplication` não tem callbacks). O botão usa o modal de confirmação do `ui.destroy_button` (ver [componentes de UI](../componentes-ui.md)).

# SEO

- **Slug:** `to_param` devolve `id-titulo-parameterizado` (título cortado em até 60 caracteres sem partir palavra, `SLUG_MAX_LENGTH`), como `/vagas/123-ajudante-de-pedreiro`. O id vem primeiro porque o `find` só lê ele (`"123-titulo".to_i`): editar o título não quebra link antigo. As ações aceitam qualquer slug; só o `show` confere e manda com 301 para `job_posting_path(vaga)`, mantendo a query string. O 301 sai com `Cache-Control: no-store`: o navegador guarda 301 para sempre, e um título que vai e volta (A → B → A) prenderia o visitante num laço.
- **Meta tags:** o partial `job_postings/_seo` põe no `<head>` (via `content_for :head`) o `link rel=canonical`, o Open Graph (`og:title` = título + lugar, como "Cozinheira em Pacoval, Prainha/PA", via `job_posting_place`, que tira a localidade da sede por começar com o nome do município; `og:description` = tipo + descrição, como "Diária · Obra na..."; `og:url`) e a `meta description` (descrição cortada em 160, via `content_for :meta_description`; o layout tem uma padrão).
- **JSON-LD:** `JobPostingsHelper#job_posting_structured_data` monta o `JobPosting` do schema.org para o Google Vagas: `employmentType` mapeado (`SCHEMA_EMPLOYMENT_TYPES`: CLT → `FULL_TIME`, temporário → `TEMPORARY`, freela → `CONTRACTOR`, diária → `PER_DIEM`, bico → `OTHER`), `validThrough` no fim do dia do prazo, `hiringOrganization` com o nome do autor e `jobLocation` com município, UF e `BR`; vaga remota ganha `TELECOMMUTE`. Sem `baseSalary`: o salário é texto livre, e o Google pede valor e unidade. O `to_json` do Rails escapa `<`, `>` e `&`, então um título com `</script>` não fecha a tag.
- **Vaga fechada:** encerrada, vencida ou de conta suspensa fica sem JSON-LD e com `meta robots noindex`, como o Google pede.
- Sitemap ainda não existe (fica para o deploy, no [plano](../plano.md)).
