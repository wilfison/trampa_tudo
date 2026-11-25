---
type: Configuration
title: Deploy (Kamal)
description: Configuração de deploy com Kamal que veio do Rails 8; ainda com valores de exemplo e sem produção no ar.
resource: ../../config/deploy.yml
tags: [config]
status: draft
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T12:00:00Z
sources:
  - resource: ../../config/deploy.yml
  - resource: ../../Dockerfile
---

# Situação

Não há produção no ar: o projeto é uma prova de conceito e o deploy fica para o fim (ver [plano](../plano.md)). O que existe é a configuração gerada pelo Rails 8:

- `config/deploy.yml`: serviço `trampa_tudo`, servidor e registry de exemplo (`192.168.0.1`, `localhost:5555`), `RAILS_MASTER_KEY` como segredo, `SOLID_QUEUE_IN_PUMA: true`, volume `trampa_tudo_storage` e aliases `console`, `shell`, `logs` e `dbc`.
- `Dockerfile` e `bin/docker-entrypoint`, com Thruster na frente do Puma.
- `.kamal/secrets` e hooks de exemplo em `.kamal/hooks/`.

# O que production já exige

- `TT_APP_HOST` e `TT_MAILER_FROM` (ou as credentials equivalentes) no boot, e as variáveis do banco (ver [configuração](configuracao.md)).
- Os quatro bancos de production (ver [banco de dados](banco-de-dados.md)).
- Um SMTP: o bloco `smtp_settings` de `production.rb` ainda está comentado (ver [e-mail](e-mail.md)).
