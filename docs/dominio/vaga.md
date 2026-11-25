---
type: Model
title: Vaga (JobPosting)
description: Vaga publicada por um usuário numa localidade, com tipo de contratação e modalidade; listada na home e editável só pelo dono.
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
---

# Visão geral

O nome `JobPosting` (e não `Job`) evita confusão com `ApplicationJob` do Active Job. A vaga pertence a um [usuário](usuario.md) e a uma [localidade](localizacao.md); o município vem por `delegate :municipality, to: :locality`.

# Schema

| Coluna | Tipo | Regra |
|---|---|---|
| `title` | string | obrigatório, até 120, `squish` |
| `description` | text | obrigatório, até 5000, `strip` |
| `user_id` | bigint | autor |
| `locality_id` | bigint | localidade; o formulário vem com a do autor pré-selecionada |
| `employment_type` | string | enum: `clt`, `temporario`, `freela`, `bico`, `diaria` |
| `work_mode` | string | enum: `presencial` (padrão), `remoto`, `hibrido` |
| `salary` | string | texto livre opcional, até 100; vazio vira `nil` |
| `job_applications_count` | integer | `counter_cache` das [candidaturas](candidatura.md) |

Os enums guardam o valor em string, legível no banco, e usam `validate: true`: valor fora da lista vira erro de validação, não `ArgumentError`. Os rótulos em português vêm do `pt-BR.yml` (`activerecord.attributes.job_posting/employment_type.clt`), lidos pelos helpers `enum_label`, `enum_options` e `enum_select`.

Scopes: `recent` (mais novas primeiro, com índice em `created_at`) e `visible` (só de autores ativos, que esconde as vagas de contas suspensas).

# Telas e regras

| Ação | Rota | Quem |
|---|---|---|
| Lista | `/` (home) | qualquer um, logado ou não |
| Ver | `/vagas/:id` | qualquer um; vaga de conta suspensa dá 404, exceto para admin |
| Publicar | `/vagas/nova` | logado com [perfil completo](../funcionalidades/perfil-completo.md), até 5 por hora ([limites](../funcionalidades/limites-de-uso.md)) |
| Editar e excluir | `/vagas/:id/editar`, `DELETE /vagas/:id` | só o dono: a busca é em `Current.user.job_postings`, e vaga de outro dá 404 |

- A home mostra as 50 vagas mais recentes (`HomeController::JOB_POSTINGS_LIMIT`, até haver paginação) em estilo fórum: título, localidade, tipo, autor, número de candidaturas e data relativa.
- O número de candidaturas da home é contado com `JobApplication.visible` agrupado por vaga, e não pelo `job_applications_count`, porque o counter cache inclui as candidaturas de contas suspensas.
- Na página da vaga, o dono vê a lista de candidatos (nome, localidade e bio); os outros logados veem "Candidatar-se" ou, se já se candidataram, a data e "Retirar candidatura". Quem não está logado vê "Entre para se candidatar", que leva ao login e volta à vaga. Se o autor está suspenso, nenhum botão aparece (só o admin chega à página, e vê o alerta).
- Excluir a vaga apaga as candidaturas num DELETE só (`dependent: :delete_all`: com `:destroy`, excluir uma conta com várias vagas dava N+1; `JobApplication` não tem callbacks). O botão usa o modal de confirmação do `ui.destroy_button` (ver [componentes de UI](../componentes-ui.md)).

Ainda não há prazo, encerramento, categoria, busca nem paginação: estão nas etapas seguintes do [plano](../plano.md).
