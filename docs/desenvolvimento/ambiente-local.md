---
type: Guide
title: Ambiente local
description: Como preparar e rodar o app em development, as rake tasks de dev e as armadilhas do zsh.
tags: [dev]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T12:00:00Z
sources:
  - resource: ../../bin/setup
  - resource: ../../Procfile.dev
  - resource: ../../lib/tasks/
---

# Pré-requisitos

- Ruby e Node nas versões de `.ruby-version` e `.node-version`, com Yarn.
- PostgreSQL e MailHog em containers Docker (`127.0.0.1:5432` e `localhost:1025`/`8025`).
- `.env` copiado de `.env.example` com as credenciais do banco (ver [configuração](../infraestrutura/configuracao.md)).

# Subir

```sh
bin/setup --skip-server   # bundle, yarn, db:prepare (idempotente)
bin/dev                   # foreman com o Procfile.dev
```

Processos do `Procfile.dev`: `web` (Rails com `RUBY_DEBUG_OPEN`), `js` (esbuild), `css` (sass), `css_prefix` (postcss) e `jobs` (Solid Queue). Ao rodar `bin/dev` em background, encerre também os filhos `esbuild`, `sass` e `postcss` no fim: eles sobrevivem à morte do foreman.

Para verificar tela, use o [dev-browser](dev-browser.md) em vez de subir servidor e logar à mão.

# Rake tasks do projeto

| Comando | O que faz |
|---|---|
| `bin/rails dev:usuario_teste` | cria usuário de dev `dev_<sufixo>@example.com` com e-mail confirmado e celular; imprime JSON `{email, senha, usuario_id, perfil, localidade}` numa linha |
| `bin/rails dev:usuario_teste[sem_celular]` | igual, sem celular (perfil incompleto) |
| `bin/rails dev:info` | localidades com ids e contagem de usuários, totais de `User` e `Session` e os usuários de dev recentes |
| `bin/rails "admin:promover[email]"` / `"admin:rebaixar[email]"` | dá ou tira o papel de admin ([admin](../funcionalidades/admin.md)) |

As tasks `dev:*` abortam em production. O domínio `example.com` é reservado: nenhum e-mail dos usuários de dev chega a alguém.

Para ler o banco de dev, use `bin/query` (ver [banco de dados](../infraestrutura/banco-de-dados.md#leitura-no-banco-de-dev)).

# Shell (zsh)

- `echo ===` quebra com "== not found" (o zsh expande `=cmd`). Use `echo "==="`.
- Glob sem match aborta o comando (`grep --include=*.rb`). Padrão para o programa vai entre aspas (`--include='*.rb'`); glob para o shell começa com `setopt nullglob;`.
