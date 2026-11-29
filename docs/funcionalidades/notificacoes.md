---
type: Feature
title: Notificações por e-mail e push
description: Avisos ao dono da vaga (nova candidatura, prazo acabando, vaga vencida, encerrada pela moderação) e aos candidatos (vaga encerrada pelo dono ou vencida), por e-mail e por Web Push, com a regra de cada evento numa classe Notification conferida de novo na hora do envio.
resource: ../../app/models/notification.rb
tags: [e-mail, vagas, pwa]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T21:00:00Z
sources:
  - resource: ../../app/models/notification.rb
  - resource: ../../app/models/notification/
  - resource: ../../app/models/push_subscription.rb
  - resource: ../../app/models/vapid.rb
  - resource: ../../app/jobs/push_notification_job.rb
  - resource: ../../app/controllers/push_subscriptions_controller.rb
  - resource: ../../app/javascript/push.js
  - resource: ../../app/mailers/job_posting_mailer.rb
  - resource: ../../app/mailers/job_application_mailer.rb
  - resource: ../../app/jobs/notify_applicants_of_closure_job.rb
  - resource: ../../app/jobs/job_posting_deadline_notifications_job.rb
  - resource: ../../config/recurring.yml
---

# Visão geral

O app avisa o que acontece com as [vagas](../dominio/vaga.md) e [candidaturas](../dominio/candidatura.md) de cada usuário, por e-mail e por notificação push no aparelho (Web Push, ver [Push](#push)). É a etapa 7 do [plano](../plano.md), junto com o [PWA](pwa.md). As preferências por canal ainda não existem: todo aviso sai por e-mail, e por push em quem ativou. Layout, componentes e entrega dos e-mails estão em [envio de e-mail](../infraestrutura/e-mail.md).

# Camada de notificação

Cada evento é uma classe em `app/models/notification/`, filha de `Notification`. Ela diz quem recebe (`recipient`), quando o aviso ainda vale (`due?`, privado), o e-mail (`mail`) e o texto do push (`push_message`: `{ title:, body:, path:, tag: }`). `Notification::X.deliver_later(record)` enfileira o e-mail e, com as chaves VAPID configuradas e algum aparelho assinado pelo destinatário, o `PushNotificationJob`; `deliver_all_later(records)` faz o mesmo em lote (um `deliver_all_later` e um `perform_all_later`, só para quem tem aparelho; o `recipient_id` evita carregar cada destinatário). Os dois conferem a regra de novo quando rodam:

- `deliverable_by_email?`: `due?` e `recipient.notifiable?` (conta ativa e e-mail confirmado). Cada action dos mailers começa com `return unless Notification::X.new(record).deliverable_by_email?`.
- `deliverable_by_push?`: `due?` e conta não suspensa. O e-mail confirmado não importa: a assinatura já está presa a uma sessão da conta.

| Classe | Registro | Recebe | E-mail |
|---|---|---|---|
| `Notification::NewApplication` | `JobApplication` | dono | `JobPostingMailer#new_application` |
| `Notification::DeadlineApproaching` | `JobPosting` | dono | `JobPostingMailer#deadline_approaching` |
| `Notification::Expired` | `JobPosting` | dono | `JobPostingMailer#expired` |
| `Notification::ClosedByAdmin` | `JobPosting` | dono | `JobPostingMailer#closed_by_admin` |
| `Notification::JobPostingClosed` | `JobApplication` | candidato | `JobApplicationMailer#job_posting_closed` |

A preferência por canal, quando vier, entra aqui: é a camada que já sabe o evento e o canal.

# Eventos

| Evento | Quem recebe | E-mail | Disparo |
|---|---|---|---|
| Nova candidatura | dono da vaga | `JobPostingMailer#new_application` | `JobApplicationsController#create`, depois do `save` (o clique duplo barrado pelo índice único não manda de novo) |
| Prazo acabando (até 3 dias antes, `JobPosting::DEADLINE_REMINDER_DAYS`) | dono | `JobPostingMailer#deadline_approaching` | `JobPostingDeadlineNotificationsJob`, diário |
| Prazo vencido | dono | `JobPostingMailer#expired` | `JobPostingDeadlineNotificationsJob`, diário |
| Prazo vencido | candidatos | `JobApplicationMailer#job_posting_closed` | o mesmo job, pelo `NotifyApplicantsOfClosureJob` |
| Encerrada pelo dono | candidatos | `JobApplicationMailer#job_posting_closed` | `JobPostingsController#close`, pelo `NotifyApplicantsOfClosureJob` |
| Encerrada pela moderação | só o dono | `JobPostingMailer#closed_by_admin` | `Admin::JobPostingClosuresController#create` |

- Quem clicou em "Encerrar" não recebe e-mail. O encerramento pela moderação não avisa os candidatos (decisão de produto: a moderação fala só com o dono). O aviso ao dono traz o motivo e a observação da moderação e diz que ele não tem mais acesso aos candidatos; o push termina com o motivo ("A moderação encerrou <título>: Spam ou propaganda.").
- O e-mail ao dono sobre a candidatura traz nome e localidade do candidato, nunca o telefone; os botões de contato ficam na página da vaga.
- Os e-mails de prazo levam à página da vaga, onde fica o botão "Renovar prazo" (renovar é um PATCH, que o link do e-mail não faz).
- Os candidatos ouvem do fim da vaga **uma vez por prazo**, venha do dono ou do job diário: `closure_notified_for` guarda o prazo já avisado, e `closure_notified!` o grava. `JobPosting#closure_notice_due?` decide no encerramento pelo dono: vaga aberta, ou vencida há até 7 dias, e ainda sem aviso para o prazo atual.
  - Encerrar de novo uma vaga já encerrada não avisa ninguém. O `close` trava a linha (`with_lock`): dois cliques ao mesmo tempo, em duas abas, avisam uma vez só.
  - Encerrar, renovar e encerrar de novo no mesmo dia não repete o aviso: o renovar do mesmo dia mantém o prazo. Isso segura o dono que tentasse mandar e-mail aos candidatos em laço.
  - Quem se candidatou a uma vaga vencida há meses não recebe nada quando o dono faz a faxina em "Minhas vagas".
  - Vaga avisada pelo dono e depois encerrada e reaberta pela moderação (que mantém o prazo) não recebe o aviso de vencimento do job: o prazo já está marcado.

# Conferido na hora do envio

O `deliver_later` e o push rodam minutos depois, e a vaga pode mudar nesse meio-tempo. A regra da `Notification` é conferida de novo nos dois; se não vale mais, a action do mailer retorna sem chamar `mail` (o Action Mailer não entrega nada) e o `PushNotificationJob` não envia:

- destinatário que não pode receber (`User#notifiable?`): conta suspensa, que nem entra para ver o aviso, ou e-mail trocado e ainda não confirmado, que pode ser de outra pessoa por erro de digitação; vale para dono e candidato. O aviso ao candidato também não sai se o dono foi suspenso, porque a vaga sumiu das listas;
- `deadline_approaching` só com a vaga ainda aberta e o prazo ainda dentro dos 3 dias (renovada no meio-tempo, não sai); `expired` só com ela ainda vencida (sem renovar nem encerrar); `new_application` não sai se a moderação encerrou a vaga; `closed_by_admin` só se a moderação não reabriu; `job_posting_closed` só com a vaga ainda fechada e não pela moderação;
- conta, vaga ou candidatura apagada antes do envio: o `rescue_from ActiveJob::DeserializationError` do `ApplicationMailer` descarta o e-mail, e o `NotifyApplicantsOfClosureJob` e o `PushNotificationJob` têm `discard_on` igual.

# Aviso aos candidatos

`NotifyApplicantsOfClosureJob.perform_later(job_posting)` percorre `job_applications.visible` em lotes (`find_in_batches`) e chama `Notification::JobPostingClosed.deliver_all_later` (e-mail e push de cada candidato). O fan-out fica no job para o controller não carregar as candidaturas. O texto diz "foi encerrada pelo dono" ou "chegou ao fim do prazo" conforme o `status` da vaga (`Notification::JobPostingClosed#reason`).

# Job diário de prazos

`JobPostingDeadlineNotificationsJob` roda todo dia às 8h de Brasília em production (`job_posting_deadline_notifications` no `config/recurring.yml`). O fuso vai na própria regra (`every day at 8am America/Sao_Paulo`): o Solid Queue lê o horário no fuso do servidor, não no `config.time_zone`. Em development, rode à mão com `bin/rails runner 'JobPostingDeadlineNotificationsJob.perform_now'`.

| Varredura | Scope | Marca |
|---|---|---|
| Lembrete | `visible.awaiting_deadline_reminder`: aberta e com `deadline_on` até hoje + 3 | `deadline_reminded_for = deadline_on` |
| Vencimento | `visible.awaiting_expiration_notice`: `closed_at` nulo, `deadline_on` vencido há até 7 dias (`EXPIRATION_NOTICE_WINDOW`) e `expiration_notified_for` diferente do prazo | `expiration_notified_for` e `closure_notified_for` = `deadline_on` |

- As colunas guardam o **prazo** do último aviso, não um boolean: a vaga renovada tem outro prazo e volta a ser avisada sem nada a resetar no `renew!`.
- O aviso de vencimento ao dono tem marcador próprio (`expiration_notified_for`): a vaga encerrada e renovada no mesmo dia mantém o prazo, e o dono ainda recebe o aviso quando ele vencer. Os candidatos, que já ouviram do encerramento desse prazo (`closure_notified_for`), não recebem de novo.
- A vaga é marcada (`update_columns`) antes de enfileirar: rodar o job duas vezes no mesmo dia não repete o aviso.
- A janela de 7 dias cobre os dias em que o job não rodou e evita, no primeiro deploy, avisar vagas vencidas há meses.
- Vaga criada já com prazo curto recebe o lembrete na manhã seguinte.

# Push

Web Push com chaves VAPID, sem serviço pago: o servidor cifra o aviso e o entrega ao serviço de push do navegador (FCM do Chrome, Mozilla, Windows, Apple), que só o repassa ao aparelho. Gem [`web-push`](https://github.com/pushpad/web-push).

## Chaves VAPID

O módulo `Vapid` (`app/models/vapid.rb`) resolve as chaves: em production lê primeiro as credentials (`vapid.public_key`, `vapid.private_key`, `vapid.subject`) e cai no ENV; em development e test lê só o ENV (`TT_VAPID_PUBLIC_KEY`, `TT_VAPID_PRIVATE_KEY`, `TT_VAPID_SUBJECT`). O `credentials.yml.enc` vale para todos os ambientes, e só production o consulta para dev e test nunca usarem as chaves de produção. O `subject` padrão é o `mailto:` do remetente dos e-mails. Variáveis em [configuração](../infraestrutura/configuracao.md).

- `bin/rails vapid:gerar` imprime um par novo, nas linhas do `.env`.
- Sem as duas chaves (`Vapid.configured?` falso), o push fica desligado: sem a seção do perfil, sem o convite, sem a `<meta>` da chave e sem envio.
- Trocar as chaves invalida as assinaturas: o `push.js` refaz a assinatura com a chave nova na próxima carga de página com login.

## Assinatura

`PushSubscription` (`user_id`, `session_id`, `endpoint` único, `p256dh_key`, `auth_key`, `user_agent`) é a assinatura de um navegador, **presa à sessão de login** em que foi feita (FK com `on_delete: :cascade`):

- Sair da conta, a sessão vencer (a faxina diária faz `delete_all`, e a cascata do banco leva as assinaturas), suspender ou excluir a conta apaga a assinatura. Num celular compartilhado, o aviso de uma conta não aparece para quem entrar depois.
- Ao entrar de novo, o navegador continua assinado: o `syncPush()` do `push.js` (no `turbo:load`, porque o login é um formulário do Turbo e não dispara o `load`) vê, pela `<meta name="push-public-key" data-subscribed>`, que a sessão nova não tem assinatura e a reenvia. **Só para quem ativou o push neste navegador** (ids no `localStorage`, `push-enabled-users`, gravados no ativar e tirados no desativar): num celular compartilhado, a próxima pessoa que entrar não ganha o push sem pedir, e vê o convite.
- O mesmo navegador com outro login passa a assinatura para a conta nova (o `create` faz o upsert pelo `endpoint`). A troca de dono exige as mesmas chaves (`p256dh`, `auth`), que só existem no aparelho e no banco: chaves diferentes são outro navegador tentando tomar o endpoint, e o `create` responde 422.
- **Só serviços de push** (`PUSH_SERVICE_HOSTS`, por HTTPS): o servidor faz POST para o endpoint que o navegador mandou, e qualquer outra URL faria do app um cliente HTTP a mando de quem assina (SSRF).

`POST /notificacoes-push` (JSON `{ subscription: { endpoint, keys: { p256dh, auth } } }`) grava; `DELETE /notificacoes-push` (`{ endpoint }`) apaga, só entre as do usuário logado. Sem login responde 401, sem redirect. Limite de 60 por hora no `create`.

## Envio

`PushNotificationJob.perform_later(notification_class, record)` remonta a notificação, confere `Vapid.configured?` e `deliverable_by_push?` e chama `PushSubscription#deliver` para cada aparelho do destinatário (`WebPush.payload_send`, TTL de 1 dia, timeout de 5 s).

- 410 (`ExpiredSubscription`), 404 (`InvalidSubscription`) e 401/403 (`Unauthorized`, assinatura feita com outra chave VAPID): a assinatura é apagada. Depois de trocar as chaves, o `syncPush()` assina de novo, com a chave nova, na próxima página com login. Uma chave privada errada no deploy também apaga as assinaturas: elas voltam assim que a chave certa estiver no ar e cada pessoa abrir o app.
- Outros erros vão para o `Rails.error.report` e não param os outros aparelhos. Sem retry: o push complementa o e-mail, e repetir o job avisaria de novo os aparelhos que já receberam.
- O payload tem `tag`: um aviso novo da mesma vaga (outra candidatura, o vencimento depois do lembrete) substitui o anterior na bandeja, com `renotify`.

## No navegador

- **Service worker** (`app/views/pwa/service-worker.js`): o `push` mostra a notificação com o ícone do app (payload que não é JSON vira o texto do aviso, para o Chrome não pôr o aviso genérico no lugar); o `notificationclick` foca a aba que já está no endereço do aviso ou abre uma nova. Nunca navega outra aba do app, que pode estar no meio de um formulário. Só caminhos da própria origem.
- **`app/javascript/push.js`**: `pushState()` (`unavailable`, `ios-needs-install`, `unsupported`, `denied`, `off` ou `on`), `enablePush()`, `disablePush()` e `syncPush()` (no `turbo:load`, em `application.js`). Com assinatura no servidor e a chave VAPID trocada, o `syncPush()` assina de novo mesmo sem o id no `localStorage`. O `enablePush()` e o `syncPush()` só esperam o service worker se ele estiver registrado, e no máximo 10 s: sem ele, o `serviceWorker.ready` nunca resolve e o botão ficaria preso. O `disablePush()` desassina o navegador antes do `DELETE`: se o `DELETE` falhar, o próximo envio recebe 410 e apaga a assinatura; na ordem inversa, uma falha deixaria o navegador assinado e o `syncPush()` religaria o push. A permissão só é pedida depois de um clique.
- **Perfil** (`profiles/_push_notifications`, controller `push-toggle`): seção "Notificações neste aparelho" com o bloco do estado atual: ativar, desativar, bloqueadas no navegador, iPhone sem o app instalado (lá o push só existe no app da tela de início, iOS 16.4+) ou navegador sem suporte.
- **Convite** (`layouts/_push_invite`, controller `push-invite`): depois de publicar uma vaga ou se candidatar (`flash[:push_invite]`), um alerta oferece ativar. Só aparece com o push em `off`; "Agora não" esconde por 30 dias (`localStorage`, `push-invite-dismissed-at`, pelo `app/javascript/dismissal.js` que a faixa de instalar também usa).

## Verificação

O Chromium do Playwright roda como janela anônima, onde o Chrome não tem Push API: lá o "Ativar" mostra o erro. Dá para conferir a seção do perfil, o convite e o handler `push` do service worker (com `ServiceWorker.deliverPushMessage` pelo CDP, no `playwright-cli run-code`). A assinatura e a entrega de verdade só num Chrome, Firefox ou Edge normal, em `localhost` (o navegador aceita como contexto seguro) ou em HTTPS.

# Testes

`test/mailers/job_posting_mailer_test.rb` e `job_application_mailer_test.rb` (destinatário, texto, conferência na hora do envio), `test/jobs/` (varreduras, uma vez só por prazo, de novo depois de renovar, candidatos suspensos de fora) e os testes de controller de candidatura, encerrar e encerramento pelo admin (`assert_enqueued_email_with`, `assert_enqueued_with(job: NotifyApplicantsOfClosureJob)`). Os previews ficam em `test/mailers/previews/`. Push: `test/models/vapid_test.rb`, `push_subscription_test.rb` e `notification_test.rb`, `test/jobs/push_notification_job_test.rb` e `test/controllers/push_subscriptions_controller_test.rb`. O envio passa por `PushSubscription.sender` (padrão `WebPush`), que os testes trocam por `PushTestHelper::FakeSender` (`with_push_sender`): o Minitest 6 não tem `stub`. Em test, sem as chaves no `.env`, o `test_helper.rb` gera um par antes do fork dos workers.
