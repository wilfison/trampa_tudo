---
type: Model
title: Candidatura (JobApplication)
description: Candidatura em um clique de um usuário a uma vaga de outro, sem mensagem nem currículo; o candidato pode retirá-la.
resource: ../../app/models/job_application.rb
tags: [vagas, concorrencia]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T22:00:00Z
sources:
  - resource: ../../app/models/job_application.rb
  - resource: ../../app/controllers/job_applications_controller.rb
  - resource: ../../app/controllers/job_application_contacts_controller.rb
  - resource: ../../app/mailers/job_application_mailer.rb
---

# Visão geral

A candidatura liga um [usuário](usuario.md) a uma [vaga](vaga.md). Não tem mensagem nem currículo: o dono da vaga decide quem contatar pelo perfil do candidato (nome, localidade e bio), mostrado na lista de candidatos da página da vaga, e fala com ele pelos botões "Ligar" e "WhatsApp" ([contato](#contato)). O nome `JobApplication` evita confusão com a classe `Application` do app.

# Schema

| Coluna | Tipo | Regra |
|---|---|---|
| `job_posting_id` | bigint | FK; `counter_cache` em `job_postings.job_applications_count` |
| `user_id` | bigint | FK; o candidato |
| `contact_attempts_count` | integer | default 0; cliques do dono em "Ligar" ou "WhatsApp" |
| `last_contact_attempt_at` | datetime | data e hora do último clique |

Índice único em `(job_posting_id, user_id)`.

# Regras

- O dono não se candidata à própria vaga (erro `:own_job_posting` em `:base`).
- Não há candidatura repetida (erro `:already_applied` em `:base`, para a mensagem sair inteira).
- Só se candidata a vaga aberta (`job_posting.open?`, erro `:job_posting_closed` em `:base`, só ao criar): a candidatura antiga segue válida depois que a vaga fecha.
- Scope `visible`: esconde as candidaturas de contas suspensas.
- Avisos por e-mail: a candidatura nova avisa o dono da vaga, e a vaga encerrada pelo dono ou vencida avisa cada candidato ([notificações](../funcionalidades/notificacoes.md)).

# Rotas

`resource :job_application` aninhado na vaga: `POST` e `DELETE /vagas/:id/candidatura`, sempre do usuário logado.

| Ação | Regras |
|---|---|
| Candidatar-se | exige [perfil completo](../funcionalidades/perfil-completo.md); até 20 por hora ([limites](../funcionalidades/limites-de-uso.md)); só em vaga `visible` e aberta |
| Retirar | apaga o registro; vale mesmo com a vaga encerrada, vencida ou escondida pela suspensão do autor, que pode ser reativado |
| Minhas candidaturas | `/minhas-candidaturas`, logado, 20 por página: cada vaga com o selo de estado; vaga de autor suspenso sai como "Indisponível", sem link (a página dá 404) |

# Contato

Na lista de candidatos, o dono vê "Ligar" e "WhatsApp" e, depois do primeiro clique, "N tentativas de contato · a última há X". Quem vai se candidatar lê, abaixo de "Candidatar-se", que o autor poderá ligar ou mandar WhatsApp.

- `POST /candidaturas/:id/contato?channel=phone|whatsapp` (`JobApplicationContactsController#create`) busca só entre as candidaturas `visible` das vagas do usuário logado: quem não é o dono, ou candidato suspenso, dá 404.
- Canal fora de `JobApplication::CONTACT_CHANNELS` dá 400. O destino sai do celular gravado (E.164), nunca do pedido: `tel:+55…` ou `https://wa.me/55…` (`contact_url`), com `allow_other_host: true`.
- `register_contact_attempt!` soma no banco (`update_counters` com `touch: :last_contact_attempt_at`), sem perder cliques simultâneos.
- Vale também com a vaga encerrada ou vencida: encerrar costuma vir depois de escolher alguém.
- Candidato que apagou o celular do perfil (`contactable?` falso) aparece com "Sem celular cadastrado" e sem os botões.
- Até 30 contatos por hora por usuário ([limites](../funcionalidades/limites-de-uso.md)); o pedido recusado (404, canal inválido, sem celular) não conta.
- O contador soma cliques: num computador sem discador, "Ligar" conta a tentativa sem abrir nada.
- "WhatsApp" abre em outra aba (`formtarget="_blank"`), para a lista de candidatos continuar aberta.
- Sem sessão, o login volta para a página da vaga (`request_authentication`), e não para a rota de contato, que só aceita POST.
- Os botões usam `ui.button ..., turbo: false` (`data-turbo="false"` no form): o Turbo não segue redirect para `tel:` nem para outro domínio.
- O número não aparece na tela, mas o link `tel:` ou `wa.me` o revela ao dono no momento do clique.

# Armadilhas tratadas

- **Clique duplo:** os dois pedidos passam na validação e o índice único barra o segundo com `RecordNotUnique`, que o controller trata como sucesso ("Candidatura enviada.").
- **Retirar duas vezes** (duas abas) não é erro: usa `find_by` em vez de `find_by!`.
- **Retorno depois do login ou do perfil:** a ação é um POST sem rota GET, então o controller guarda a URL da página da vaga em vez de `request.url`.
- O `set_job_posting` roda antes do gate de perfil, para vaga inexistente dar 404 em vez de virar página de retorno.
