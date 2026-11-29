---
type: Feature
title: Notificações por e-mail
description: Avisos por e-mail ao dono da vaga (nova candidatura, prazo acabando, vaga vencida, encerrada pela moderação) e aos candidatos (vaga encerrada pelo dono ou vencida), enviados com deliver_later e conferidos de novo na hora do envio.
resource: ../../app/mailers/job_posting_mailer.rb
tags: [e-mail, vagas]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T22:00:00Z
sources:
  - resource: ../../app/mailers/job_posting_mailer.rb
  - resource: ../../app/mailers/job_application_mailer.rb
  - resource: ../../app/jobs/notify_applicants_of_closure_job.rb
  - resource: ../../app/jobs/job_posting_deadline_notifications_job.rb
  - resource: ../../config/recurring.yml
---

# Visão geral

O app avisa por e-mail o que acontece com as [vagas](../dominio/vaga.md) e [candidaturas](../dominio/candidatura.md) de cada usuário. É a segunda parte da etapa 7 do [plano](../plano.md), depois do [PWA](pwa.md). O push e as preferências por canal ainda não existem: por enquanto todo aviso sai para todo mundo. Layout, componentes e entrega dos e-mails estão em [envio de e-mail](../infraestrutura/e-mail.md).

# Eventos

| Evento | Quem recebe | E-mail | Disparo |
|---|---|---|---|
| Nova candidatura | dono da vaga | `JobPostingMailer#new_application` | `JobApplicationsController#create`, depois do `save` (o clique duplo barrado pelo índice único não manda de novo) |
| Prazo acabando (até 3 dias antes, `JobPosting::DEADLINE_REMINDER_DAYS`) | dono | `JobPostingMailer#deadline_approaching` | `JobPostingDeadlineNotificationsJob`, diário |
| Prazo vencido | dono | `JobPostingMailer#expired` | `JobPostingDeadlineNotificationsJob`, diário |
| Prazo vencido | candidatos | `JobApplicationMailer#job_posting_closed` | o mesmo job, pelo `NotifyApplicantsOfClosureJob` |
| Encerrada pelo dono | candidatos | `JobApplicationMailer#job_posting_closed` | `JobPostingsController#close`, pelo `NotifyApplicantsOfClosureJob` |
| Encerrada pela moderação | só o dono | `JobPostingMailer#closed_by_admin` | `Admin::JobPostingClosuresController#create` |

- Quem clicou em "Encerrar" não recebe e-mail. O encerramento pela moderação não avisa os candidatos (decisão de produto: a moderação fala só com o dono).
- O e-mail ao dono sobre a candidatura traz nome e localidade do candidato, nunca o telefone; os botões de contato ficam na página da vaga.
- Os e-mails de prazo levam à página da vaga, onde fica o botão "Renovar prazo" (renovar é um PATCH, que o link do e-mail não faz).
- Os candidatos ouvem do fim da vaga **uma vez por prazo**, venha do dono ou do job diário: `closure_notified_for` guarda o prazo já avisado, e `closure_notified!` o grava. `JobPosting#closure_notice_due?` decide no encerramento pelo dono: vaga aberta, ou vencida há até 7 dias, e ainda sem aviso para o prazo atual.
  - Encerrar de novo uma vaga já encerrada não avisa ninguém.
  - Encerrar, renovar e encerrar de novo no mesmo dia não repete o aviso: o renovar do mesmo dia mantém o prazo. Isso segura o dono que tentasse mandar e-mail aos candidatos em laço.
  - Quem se candidatou a uma vaga vencida há meses não recebe nada quando o dono faz a faxina em "Minhas vagas".
  - Vaga avisada pelo dono e depois encerrada e reaberta pela moderação (que mantém o prazo) não recebe o aviso de vencimento do job: o prazo já está marcado.

# Conferido na hora do envio

O `deliver_later` roda minutos depois, e a vaga pode mudar nesse meio-tempo. Cada action confere o estado de novo e, se não vale mais, retorna sem chamar `mail` (o Action Mailer não entrega nada):

- destinatário que não pode receber (`User#notifiable?`): conta suspensa, que nem entra para ver o aviso, ou e-mail trocado e ainda não confirmado, que pode ser de outra pessoa por erro de digitação; vale para dono e candidato. O aviso ao candidato também não sai se o dono foi suspenso, porque a vaga sumiu das listas;
- `deadline_approaching` só com a vaga ainda aberta e o prazo ainda dentro dos 3 dias (renovada no meio-tempo, não sai); `expired` só com ela ainda vencida (sem renovar nem encerrar); `new_application` não sai se a moderação encerrou a vaga; `closed_by_admin` só se a moderação não reabriu; `job_posting_closed` só com a vaga ainda fechada e não pela moderação;
- conta, vaga ou candidatura apagada antes do envio: o `rescue_from ActiveJob::DeserializationError` do `ApplicationMailer` descarta o e-mail, e o `NotifyApplicantsOfClosureJob` tem `discard_on` igual.

# Aviso aos candidatos

`NotifyApplicantsOfClosureJob.perform_later(job_posting)` percorre `job_applications.visible` em lotes (`find_in_batches`) e enfileira um e-mail por candidato com `ActionMailer.deliver_all_later`. O fan-out fica no job para o controller não carregar as candidaturas. O texto diz "foi encerrada pelo dono" ou "chegou ao fim do prazo" conforme o `status` da vaga.

# Job diário de prazos

`JobPostingDeadlineNotificationsJob` roda todo dia às 8h de Brasília em production (`job_posting_deadline_notifications` no `config/recurring.yml`). O fuso vai na própria regra (`every day at 8am America/Sao_Paulo`): o Solid Queue lê o horário no fuso do servidor, não no `config.time_zone`. Em development, rode à mão com `bin/rails runner 'JobPostingDeadlineNotificationsJob.perform_now'`.

| Varredura | Scope | Marca |
|---|---|---|
| Lembrete | `visible.awaiting_deadline_reminder`: aberta e com `deadline_on` até hoje + 3 | `deadline_reminded_for = deadline_on` |
| Vencimento | `visible.awaiting_expiration_notice`: `closed_at` nulo e `deadline_on` vencido há até 7 dias (`EXPIRATION_NOTICE_WINDOW`) | `closure_notified_for = deadline_on` (`closure_notified!`) |

- As colunas guardam o **prazo** do último aviso, não um boolean: a vaga renovada tem outro prazo e volta a ser avisada sem nada a resetar no `renew!`.
- A vaga é marcada (`update_columns`) antes de enfileirar: rodar o job duas vezes no mesmo dia não repete o aviso.
- A janela de 7 dias cobre os dias em que o job não rodou e evita, no primeiro deploy, avisar vagas vencidas há meses.
- Vaga criada já com prazo curto recebe o lembrete na manhã seguinte.

# Testes

`test/mailers/job_posting_mailer_test.rb` e `job_application_mailer_test.rb` (destinatário, texto, conferência na hora do envio), `test/jobs/` (varreduras, uma vez só por prazo, de novo depois de renovar, candidatos suspensos de fora) e os testes de controller de candidatura, encerrar e encerramento pelo admin (`assert_enqueued_email_with`, `assert_enqueued_with(job: NotifyApplicantsOfClosureJob)`). Os previews ficam em `test/mailers/previews/`.
