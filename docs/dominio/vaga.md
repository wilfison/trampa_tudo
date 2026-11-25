---
type: Model
title: Vaga (JobPosting)
description: Vaga publicada por um usuário numa localidade, com tipo de contratação, modalidade e prazo; listada na home enquanto aberta e editável, encerrável e renovável só pelo dono.
resource: ../../app/models/job_posting.rb
tags: [vagas, localizacao]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T20:00:00Z
sources:
  - resource: ../../app/models/job_posting.rb
  - resource: ../../app/controllers/job_postings_controller.rb
  - resource: ../../app/controllers/home_controller.rb
  - resource: ../../app/helpers/job_postings_helper.rb
  - resource: ../../app/controllers/my_job_postings_controller.rb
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
| `closed_at` | datetime | preenchido quando o dono encerra |

Os enums guardam o valor em string, legível no banco, e usam `validate: true`: valor fora da lista vira erro de validação, não `ArgumentError`. Os rótulos em português vêm do `pt-BR.yml` (`activerecord.attributes.job_posting/employment_type.clt`), lidos pelos helpers `enum_label`, `enum_options` e `enum_select`.

Scopes: `recent` (mais novas primeiro, com índice em `created_at`), `visible` (só de autores ativos, que esconde as vagas de contas suspensas) e `open` (`closed_at` nulo e `deadline_on` de hoje em diante, com índice parcial em `deadline_on WHERE closed_at IS NULL`).

# Prazo e estado

- `status` devolve `:open`, `:closed` (encerrada pelo dono) ou `:expired` (prazo vencido); o encerramento vence o prazo. `open?`, `closed?` e `expired?` dizem o mesmo. O selo da tela vem de `JobPostingsHelper#job_posting_status_badge`.
- A validação do intervalo do prazo só roda quando `deadline_on` muda: editar o título de uma vaga vencida não falha pelo prazo antigo.
- `close!` grava `closed_at`. `renew!` limpa `closed_at` e põe o prazo em hoje + 30, então também reabre a vaga encerrada.
- `renewable?` (encerrada ou com prazo antes de hoje + 30) controla o botão "Renovar prazo": renovar nunca encurta um prazo mais longo.
- As vagas criadas antes da coluna ganharam, na migração, a data de criação (no fuso do app) + 30 dias.
- `Date.current` segue o fuso `Brasilia` (`config.time_zone`): a vaga vence à meia-noite de Brasília.

# Telas e regras

| Ação | Rota | Quem |
|---|---|---|
| Lista | `/` (home) e `/categorias/:slug` | qualquer um, logado ou não; só vagas `visible.open`, em seções por [categoria](categoria.md) |
| Ver | `/vagas/:id` | qualquer um, mesmo encerrada ou vencida; vaga de conta suspensa dá 404, exceto para admin |
| Publicar | `/vagas/nova` | logado com [perfil completo](../funcionalidades/perfil-completo.md), até 5 por hora ([limites](../funcionalidades/limites-de-uso.md)) |
| Editar e excluir | `/vagas/:id/editar`, `DELETE /vagas/:id` | só o dono: a busca é em `Current.user.job_postings`, e vaga de outro dá 404 |
| Encerrar e renovar | `PATCH /vagas/:id/encerrar`, `PATCH /vagas/:id/renovar` | só o dono, como editar; os dois pedem confirmação |
| Minhas vagas | `/minhas-vagas` | logado; todas as vagas do usuário, com o selo de estado e o número de candidaturas |

- A home mostra uma seção por [categoria](categoria.md), com as 5 vagas mais recentes de cada (`HomeController::SECTION_LIMIT`); a página da categoria mostra até 50 (`HomeController::JOB_POSTINGS_LIMIT`, até haver paginação). Cada vaga sai em estilo fórum (partial `job_postings/_list_item`): título, localidade, tipo, autor, número de candidaturas e data relativa.
- O número de candidaturas das listas é contado com `JobApplication.visible` agrupado por vaga, e não pelo `job_applications_count`, porque o counter cache inclui as candidaturas de contas suspensas.
- Na página da vaga, o dono vê a lista de candidatos (nome, localidade e bio); os outros logados veem "Candidatar-se" ou, se já se candidataram, a data e "Retirar candidatura". Em vaga encerrada ou vencida, quem não se candidatou vê "Esta vaga não recebe mais candidaturas." no lugar do botão. Quem não está logado vê "Entre para se candidatar", que leva ao login e volta à vaga. Se o autor está suspenso, nenhum botão aparece (só o admin chega à página, e vê o alerta).
- Excluir a vaga apaga as candidaturas num DELETE só (`dependent: :delete_all`: com `:destroy`, excluir uma conta com várias vagas dava N+1; `JobApplication` não tem callbacks). O botão usa o modal de confirmação do `ui.destroy_button` (ver [componentes de UI](../componentes-ui.md)).

Ainda não há categoria, busca nem paginação: estão nas etapas seguintes do [plano](../plano.md).
