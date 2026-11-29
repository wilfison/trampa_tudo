---
type: Model
title: Denúncia (Report)
description: Denúncia de vaga feita por um usuário com e-mail confirmado (motivo de uma lista e detalhe opcional), revisada pelo admin na fila /admin/denuncias.
resource: ../../app/models/report.rb
tags: [abuso, vagas]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T21:00:00Z
sources:
  - resource: ../../app/models/report.rb
  - resource: ../../app/controllers/reports_controller.rb
  - resource: ../../app/controllers/admin/reports_controller.rb
  - resource: ../../app/controllers/admin/report_reviews_controller.rb
  - resource: ../../db/migrate/20261125180000_create_reports.rb
---

# Visão geral

A denúncia liga um [usuário](usuario.md) a uma [vaga](vaga.md) de outro, com um motivo. Ela não esconde a vaga sozinha: o [admin](../funcionalidades/admin.md#denúncias) revisa na fila e decide se encerra, remove ou suspende o autor. Assim, um grupo de contas não consegue derrubar uma vaga legítima.

# Schema

| Coluna | Tipo | Regra |
|---|---|---|
| `job_posting_id` | FK | obrigatória |
| `user_id` | FK | quem denunciou; obrigatória |
| `reason` | string (enum) | `golpe`, `ofensivo`, `discriminacao`, `falsa`, `spam` ou `outro`; obrigatório. Rótulos em `activerecord.attributes.report/reason` |
| `details` | text | opcional, até 500 caracteres (`DETAILS_MAX_LENGTH`), obrigatório com `outro`; em branco vira `nil` |
| `status` | string (enum) | `pending` (padrão), `resolved` ou `dismissed` |
| `reviewed_at` | datetime | quando o admin resolveu ou descartou |

- Índice único em `(job_posting_id, user_id)`: uma denúncia por usuário por vaga, mesmo depois de revisada. A validação `not_already_reported` dá a mensagem, e o índice barra a corrida.
- Índice em `(status, job_posting_id)` para a fila.
- O dono não denuncia a própria vaga (`not_own_job_posting`).
- Scopes: `pending` (do enum), `reviewed` (resolvidas e descartadas) e `queued`, as pendentes de contas ativas que a fila mostra. Quem foi suspenso por abusar das denúncias sai da fila e do badge, e reativar a conta devolve as denúncias.
- `Report.review!(job_posting, outcome, until_id:)` marca de uma vez as pendentes da fila (`queued`, sem as de contas suspensas, que reativar devolve) com `id <= until_id`, com `update_all`. Só aceita `resolved` e `dismissed`. O `until_id` é a denúncia mais nova que o admin viu: uma que chega depois de a fila abrir fica pendente, em vez de ser revisada sem ninguém ler.
- `dependent: :delete_all` em `JobPosting` e `User`: remover a vaga ou excluir a conta ([LGPD](../funcionalidades/lgpd.md)) apaga as denúncias.

# Denunciar

| Rota | Ação |
|---|---|
| `GET /vagas/:id/denuncia` | form: motivo em radios e detalhe |
| `POST /vagas/:id/denuncia` | cria e volta para a vaga com "Denúncia enviada. A moderação vai analisar." |

- Exige login e e-mail confirmado (`require_verified_email`), mas não o celular. Sem login, o GET volta ao form depois de entrar, e o POST volta para a vaga. Sem o e-mail confirmado, guarda a volta em `session[:return_to_after_completing_profile]`, a mesma do [perfil completo](../funcionalidades/perfil-completo.md): depois de confirmar, retoma a denúncia. Sem celular, passa antes pelo perfil.
- Só vaga `visible`: escondida dá 404.
- O dono, o admin (que modera pela fila) e quem já denunciou voltam para a vaga com aviso. O clique duplo (`RecordNotUnique`) vira o mesmo notice de sucesso.
- [Limite](../funcionalidades/limites-de-uso.md): 10 denúncias por hora por usuário.
- Na página da vaga, quem não é dono nem admin (inclusive o visitante) vê o link "Denunciar vaga". Quem já denunciou vê "Você denunciou esta vaga em DATA".
- O autor da vaga não vê quem denunciou, só o admin.
