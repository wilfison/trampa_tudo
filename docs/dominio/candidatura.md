---
type: Model
title: Candidatura (JobApplication)
description: Candidatura em um clique de um usuário a uma vaga de outro, sem mensagem nem currículo; o candidato pode retirá-la.
resource: ../../app/models/job_application.rb
tags: [vagas, concorrencia]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T12:00:00Z
sources:
  - resource: ../../app/models/job_application.rb
  - resource: ../../app/controllers/job_applications_controller.rb
---

# Visão geral

A candidatura liga um [usuário](usuario.md) a uma [vaga](vaga.md). Não tem mensagem nem currículo: o dono da vaga decide quem contatar pelo perfil do candidato (nome, localidade e bio), mostrado na lista de candidatos da página da vaga. O nome `JobApplication` evita confusão com a classe `Application` do app.

# Schema

| Coluna | Tipo | Regra |
|---|---|---|
| `job_posting_id` | bigint | FK; `counter_cache` em `job_postings.job_applications_count` |
| `user_id` | bigint | FK; o candidato |

Índice único em `(job_posting_id, user_id)`.

# Regras

- O dono não se candidata à própria vaga (erro `:own_job_posting` em `:base`).
- Não há candidatura repetida (erro `:already_applied` em `:base`, para a mensagem sair inteira).
- Só se candidata a vaga aberta (`job_posting.open?`, erro `:job_posting_closed` em `:base`, só ao criar): a candidatura antiga segue válida depois que a vaga fecha.
- Scope `visible`: esconde as candidaturas de contas suspensas.

# Rotas

`resource :job_application` aninhado na vaga: `POST` e `DELETE /vagas/:id/candidatura`, sempre do usuário logado.

| Ação | Regras |
|---|---|
| Candidatar-se | exige [perfil completo](../funcionalidades/perfil-completo.md); até 20 por hora ([limites](../funcionalidades/limites-de-uso.md)); só em vaga `visible` e aberta |
| Retirar | apaga o registro; vale mesmo com a vaga encerrada, vencida ou escondida pela suspensão do autor, que pode ser reativado |
| Minhas candidaturas | `/minhas-candidaturas`, logado: cada vaga com o selo de estado; vaga de autor suspenso sai como "Indisponível", sem link (a página dá 404) |

# Armadilhas tratadas

- **Clique duplo:** os dois pedidos passam na validação e o índice único barra o segundo com `RecordNotUnique`, que o controller trata como sucesso ("Candidatura enviada.").
- **Retirar duas vezes** (duas abas) não é erro: usa `find_by` em vez de `find_by!`.
- **Retorno depois do login ou do perfil:** a ação é um POST sem rota GET, então o controller guarda a URL da página da vaga em vez de `request.url`.
- O `set_job_posting` roda antes do gate de perfil, para vaga inexistente dar 404 em vez de virar página de retorno.
