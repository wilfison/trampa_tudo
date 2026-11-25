---
type: Configuration
title: Banco de dados
description: PostgreSQL em container Docker, com bancos separados para Solid Queue, Solid Cable e Solid Cache conforme o ambiente.
resource: ../../config/database.yml
tags: [config]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-25T18:00:00Z
sources:
  - resource: ../../config/database.yml
  - resource: ../../db/schema.rb
---

# Visão geral

O PostgreSQL roda num container Docker em `127.0.0.1:5432`. As credenciais vêm das variáveis `TT_DATABASE_*` (ver [configuração](configuracao.md)).

# Bancos por ambiente

| Ambiente | Banco | Uso | Schema |
|---|---|---|---|
| development | `trampa_tudo_development` (`primary`) | app | `db/schema.rb` |
| development | `trampa_tudo_queue` (`queue`) | Solid Queue (jobs, e-mails com `deliver_later`) | `db/queue_schema.rb` |
| development | `trampa_tudo_cable` (`cable`) | Solid Cable | `db/cable_schema.rb` |
| test | `trampa_tudo_test` | um banco só | |
| production | `trampa_tudo_production` e `_cache`, `_queue`, `_cable` | app, Solid Cache, Solid Queue, Solid Cable | `db/cache_schema.rb` etc. |

As tabelas do app estão descritas no [domínio](../dominio/index.md). Restrições que valem lembrar: os índices únicos sem diferenciar maiúsculas em município e localidade (`lower(name)`), o único em `users.email_address` e o único em `job_applications (job_posting_id, user_id)`, que barra corridas tratadas nos controllers. A extensão `unaccent` vem pela migration da busca; o vetor `job_postings.search_vector` não é coluna gerada (ver [vaga](../dominio/vaga.md#busca-e-filtros)).

# Leitura no banco de dev

Para consultar (contagem, id, exemplo, schema), use `bin/query`, que só lê e devolve JSON:

```sh
bin/query 'User.count'
bin/query --sql 'SELECT locality_id, COUNT(*) FROM users GROUP BY locality_id'
bin/query schema users
```

`bin/rails runner` fica só para criar ou mudar dado de teste. `bin/rails dev:info` resume o banco de dev (localidades com ids, contagens e usuários de dev); ver [ambiente local](../desenvolvimento/ambiente-local.md).
