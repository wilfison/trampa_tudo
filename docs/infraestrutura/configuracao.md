---
type: Configuration
title: Configuração e variáveis de ambiente
description: Variáveis TT_* lidas do .env (dotenv) ou das credentials pelo helper AppConfig, por ambiente.
resource: ../../config/app_config.rb
tags: [config, seguranca]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T23:30:00Z
sources:
  - resource: ../../config/app_config.rb
  - resource: ../../.env.example
  - resource: ../../config/environments/
  - resource: ../../app/models/vapid.rb
---

# AppConfig

`config/app_config.rb` lê a variável de ENV e, se ela estiver ausente ou vazia, cai em `Rails.application.credentials` pelo caminho indicado:

```ruby
AppConfig.fetch("TT_DATABASE_HOST", :database, :host)            # KeyError se não houver nenhum
AppConfig.fetch_with_default("TT_SMTP_PORT", :smtp, :port, default: 1025)
```

Use esse helper para toda configuração sensível nova. Ele é carregado em `config/application.rb` antes do Rails, por isso funciona no ERB do `database.yml`.

O `.env` (fora do git, modelo em `.env.example`) é lido pela gem `dotenv`, que só existe em development e test.

# Variáveis

| Variável | Credentials | Ambientes | Uso |
|---|---|---|---|
| `TT_DATABASE_HOST` | `database.host` | todos | host do PostgreSQL ([banco](banco-de-dados.md)) |
| `TT_DATABASE_PORT` | `database.port` | todos | opcional, padrão 5432 |
| `TT_DATABASE_USERNAME` | `database.username` | todos | usuário do banco; em production o `database.yml` fixa `trampa_tudo`, mas a variável continua obrigatória porque o bloco `default` a lê |
| `TT_DATABASE_PASSWORD` | `database.password` | todos | senha do banco |
| `TT_SMTP_ADDRESS` | `smtp.address` | development | opcional, padrão `localhost` ([e-mail](e-mail.md)) |
| `TT_SMTP_PORT` | `smtp.port` | development | opcional, padrão 1025 |
| `TT_APP_HOST` | `app.host` | production | host dos links nos e-mails (com `https`); obrigatório no boot |
| `TT_MAILER_FROM` | `mailer.from` | production | remetente dos e-mails; obrigatório no boot |
| `TT_ERRORS_EMAIL_TO` | `errors.email_to` | production | opcional; destinatário do aviso de erro novo ou reaberto ([erros](../funcionalidades/admin.md#erros)). Sem ele, não há aviso |
| `TT_GOOGLE_CLIENT_ID`, `TT_GOOGLE_CLIENT_SECRET` | `google.client_id`, `google.client_secret` | todos | opcionais; client OAuth do Google. Sem as duas, o [login com Google](../funcionalidades/login-com-google.md) fica desligado |
| `TT_VAPID_PUBLIC_KEY`, `TT_VAPID_PRIVATE_KEY` | `vapid.public_key`, `vapid.private_key` | todos | opcionais; chaves do Web Push (gere com `bin/rails vapid:gerar`). Sem as duas, o [push](../funcionalidades/notificacoes.md#push) fica desligado. **Lidas pelo módulo `Vapid`, não pelo `AppConfig`, e na ordem inversa:** credentials primeiro, só em production; ENV depois (e só o ENV em development e test) |
| `TT_VAPID_SUBJECT` | `vapid.subject` | todos | opcional; contato do app para o serviço de push (`mailto:` ou `https:`). Padrão: `mailto:` do remetente dos e-mails |
| `TT_GOOGLE_MOCK` | | development | opcional; e-mail da conta do Google simulada, sem falar com o Google ([dev-browser](../desenvolvimento/dev-browser.md#login-com-google)) |
| `SOLID_QUEUE_IN_PUMA` | | production, `bin/dev-browser` | roda o Solid Queue dentro do Puma |

Development e test usam host e remetente fixos nos arquivos de ambiente (`localhost:3000` / `example.com` e `Trampa Tudo <nao-responda@trampatudo.localhost>`).

# Outros ajustes globais

- Idioma `pt-BR` (único disponível, com `rails-i18n`) e fuso `Brasilia`, em `config/application.rb`.
- `allow_browser versions: :modern` no `ApplicationController`.
- `config/initializers/field_error_proc.rb`: campo com erro ganha a classe `is-invalid` do Bootstrap em vez do `<div class="field_with_errors">` do Rails, que quebra o layout.
- Cache: `memory_store` em development, `null_store` em test e Solid Cache em production; os [limites de uso](../funcionalidades/limites-de-uso.md) dependem dele.
