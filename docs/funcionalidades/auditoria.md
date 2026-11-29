---
type: Feature
title: Trilha de auditoria (AuditEvent)
description: Tabela audit_events que registra quem fez o quê e quando nas ações de moderação e de conta, com tela só de leitura em /admin/auditoria.
resource: ../../app/models/audit_event.rb
tags: [admin, seguranca, lgpd]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T21:00:00Z
sources:
  - resource: ../../app/models/audit_event.rb
  - resource: ../../app/controllers/admin/audit_events_controller.rb
  - resource: ../../app/helpers/admin_helper.rb
  - resource: ../../config/recurring.yml
---

# Visão geral

`AuditEvent` guarda um evento por ação relevante: autor, ação, alvo, detalhes, IP e data. É registro explícito, feito no ponto da ação; não há gem de versão de model. A tela `/admin/auditoria` é só de leitura e segue o gate do [admin](admin.md) (404 para quem não é admin).

# Tabela `audit_events`

| Coluna | Nota |
|---|---|
| `actor_id` | quem fez; nulo quando a conta foi excluída (`ON DELETE SET NULL`) |
| `action` | chave de `AuditEvent::ACTIONS`, que também traz o rótulo em português |
| `subject_type`, `subject_id` | o alvo, sem FK: o evento sobrevive à exclusão da vaga ou da conta |
| `subject_label` | título da vaga ou nome, copiado na hora |
| `metadata` | detalhes em `jsonb` |
| `ip_address` | de `Current.ip_address`, preenchido num `before_action` do `ApplicationController` |
| `created_at` | não há `updated_at` |

O model é só inserção: `readonly?` devolve `persisted?`, então `update` e `destroy` levantam `ReadOnlyRecord`. A limpeza e a anonimização usam `delete_all` e `update_all`.

# Como registrar

```ruby
AuditEvent.record("user.suspend", subject: @user) { @user.suspend! }
```

- Com bloco, a ação e o evento vão na mesma transação: se um falha, o outro não fica.
- O evento só é gravado se o bloco devolver algo verdadeiro. Um `save` que falha não deixa registro.
- O alvo é lido depois do bloco, porque o id de um registro novo só existe ali.
- O autor padrão é o `Current.user`; ações sem login (redefinir a senha) passam `actor:`.
- Os argumentos extras viram o `metadata`.

Ação nova de admin ou de segurança da conta: acrescente a chave em `ACTIONS`, registre com `record` e cubra em `test/integration/audit_trail_test.rb`.

# Ações registradas

| Ação | Onde | Detalhes |
|---|---|---|
| `user.suspend`, `user.reactivate` | `Admin::SuspensionsController` | só quando muda de fato |
| `job_posting.close_by_admin`, `job_posting.reopen_by_admin` | `Admin::JobPostingClosuresController` | só quando muda de fato; o encerramento guarda `reason` (o rótulo do motivo) |
| `job_posting.remove` | `Admin::JobPostingsController#destroy` | `author_id`, `reports` |
| `reports.resolve`, `reports.dismiss` | `Admin::ReportReviewsController`; `reports.resolve` também no `Admin::JobPostingClosuresController`, ao encerrar com denúncias pendentes | alvo é a vaga; `count` |
| `category.create`, `category.update`, `category.destroy` | `Admin::CategoriesController` | no `update`, o antes e o depois de nome, slug e posição |
| `session.create` | `start_new_session_for` (`Authentication`) | login e o primeiro acesso do cadastro |
| `password.reset` | `PasswordsController#update` | |
| `account.email_change` | `ProfilesController` | `from`, `to` |
| `identity.link`, `identity.unlink` | `User#link_google_account` (login com senha ou perfil), `GoogleIdentitiesController#destroy` | vínculo com o [Google](login-com-google.md) |
| `account.destroy` | `ProfilesController#destroy` | sem autor, sem nome e sem IP: só o id da conta; se havia vaga encerrada pela moderação, `moderated_job_postings` e `reports` |

Ficam de fora a tentativa de login que falha e as ações comuns (publicar vaga, candidatar-se), que as próprias tabelas já registram.

# Tela

- `/admin/auditoria?event=&user_id=&from=&to=` (`Admin::AuditEventsController#index`), 20 por página, dos mais recentes aos mais antigos.
- `event` filtra pela ação; `from` e `to` (datas ISO; inválida ou fora da faixa é ignorada) pelo período; `user_id` pega a conta como autora ou como alvo (`AuditEvent.involving`).
- Alvo que não existe mais aparece com o rótulo copiado e "(não existe mais)"; autor nulo aparece como "Conta excluída".
- A [tela da vaga](admin.md#tela-da-vaga) no admin mostra o card "Histórico da moderação" (`admin/audit_events/_history`), e a lista de usuários tem o link "Histórico" de cada conta.

# Retenção e LGPD

- Eventos de conta (`AuditEvent::ACCOUNT_ACTIONS`) valem 6 meses; os demais, 1 ano (scope `expired`). A tarefa `clear_expired_audit_events` do `config/recurring.yml` apaga os vencidos todo dia, só em production.
- Na exclusão da conta, o `before_destroy` do `User` chama `AuditEvent.anonymize!`: apaga os eventos de conta da pessoa e, nos demais, zera o autor, o IP e o nome quando o alvo é a própria conta. Fica o fato e a data.
- A [política de privacidade](lgpd.md) informa o registro e os prazos.

# Testes

`test/models/audit_event_test.rb`, `test/integration/audit_trail_test.rb` (um teste por ação) e `test/controllers/admin/audit_events_controller_test.rb`.
