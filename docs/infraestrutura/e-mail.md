---
type: Configuration
title: Envio de e-mail
description: Mailers do app, entrega com deliver_later pelo Solid Queue e captura no MailHog em development.
resource: ../../app/mailers/
tags: [e-mail, config]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T20:00:00Z
sources:
  - resource: ../../app/mailers/
  - resource: ../../config/environments/development.rb
  - resource: ../../test/mailers/previews/
---

# Mailers

| Mailer | Assunto | Quando |
|---|---|---|
| `EmailVerificationMailer#code` | "Confirme seu e-mail no Trampa Tudo" | cadastro, reenvio e troca de e-mail ([verificação](../funcionalidades/verificacao-de-email.md)) |
| `EmailVerificationMailer#email_changed` | "O e-mail da sua conta no Trampa Tudo foi trocado" | troca de e-mail, para o endereço antigo |
| `PasswordsMailer#reset` | "Redefina sua senha no Trampa Tudo" | "esqueci a senha" ([autenticação](../funcionalidades/autenticacao.md)) |

Todos são enviados com `deliver_later` e cada um tem versão HTML e texto (`app/views/*_mailer/`, layout `mailer`). Há previews em `test/mailers/previews/`.

# Entrega por ambiente

| Ambiente | Entrega | Jobs |
|---|---|---|
| development | SMTP para o MailHog (container Docker, SMTP em `localhost:1025`, interface em http://localhost:8025), que captura sem entregar; `TT_SMTP_ADDRESS`/`TT_SMTP_PORT` trocam o endereço | Solid Queue no processo `jobs` do `bin/dev`, ou dentro do Puma quando o `bin/dev-browser` sobe o próprio servidor |
| test | `:test` (`ActionMailer::Base.deliveries`) | |
| production | ainda sem SMTP configurado (o bloco `smtp_settings` está comentado); exige `TT_APP_HOST` e `TT_MAILER_FROM` | Solid Queue no Puma |

Com o `bin/dev` no ar, o processo `jobs` do foreman não recarrega código: mudou config ou mailer, reinicie o `bin/dev` antes de conferir e-mail.

# Conferir e-mail em development

O [dev-browser](../desenvolvimento/dev-browser.md) lê o MailHog: `bin/dev-browser mail`, `mail espera`, `mail codigo` e `mail link`.
