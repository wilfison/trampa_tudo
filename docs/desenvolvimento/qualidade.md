---
type: Guide
title: Lint, CI e git hooks
description: Linters do Ruby, HAML, JS e SCSS, a pipeline local bin/ci, o workflow do GitHub e os git hooks do Overcommit.
resource: ../../config/ci.rb
tags: [testes]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T20:00:00Z
sources:
  - resource: ../../config/ci.rb
  - resource: ../../.github/workflows/ci.yml
  - resource: ../../.overcommit.yml
  - resource: ../../bin/lint-changed
---

# Linters

| Comando | O que checa |
|---|---|
| `bin/rubocop` | Ruby (`rubocop-rails-omakase`, `.rubocop.yml`) |
| `bin/haml-lint` | templates HAML (`.haml-lint.yml`); também roda o RuboCop no Ruby embutido nos templates |
| `yarn lint [--fix]` / `yarn lint:fix` | ESLint em `app/javascript` e nos `*.config.mjs`, com o Prettier como regra |
| `yarn format` / `yarn format:check` | Prettier no JS e no SCSS (`.prettierrc`: aspas simples, sem ponto e vírgula, 100 colunas) |
| `bin/lint-changed [-a]` | RuboCop e haml-lint só nos arquivos alterados em relação ao HEAD (inclui os não rastreados); `-a` corrige antes. Falha se não houver arquivo, porque lista vazia quase sempre é engano |

# bin/ci

Pipeline local completa, definida em `config/ci.rb`, na ordem: setup, RuboCop, haml-lint, ESLint, Prettier, bundler-audit, `yarn audit`, Brakeman (falha em warning), testes, `db:seed:replant` em test (confere o [seed](../dominio/localizacao.md#seed)) e testes de sistema.

# GitHub Actions

`.github/workflows/ci.yml` roda em pull request e em push na `main`, com quatro jobs: `scan_ruby` (Brakeman e bundler-audit), `lint` (RuboCop e haml-lint), `test` e `system-test` (com PostgreSQL de serviço; screenshots de falha viram artefato).

# Overcommit (git hooks)

Configurado em `.overcommit.yml`. Depois de alterar esse arquivo, rode `bundle exec overcommit --sign`.

- **pre-commit:** RuboCop e haml-lint (só nas linhas alteradas), ESLint nos JS alterados e espaço em branco no fim da linha. O `include` do Overcommit não expande chaves (`*.{js,mjs}`): use um padrão por extensão.
- **commit-msg:** Conventional Commits, `<tipo>(<escopo>): <descrição>`, com os tipos `build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test`. Assunto até 75 colunas, corpo até 150. Mensagens que começam com `Merge`, `Revert`, `fixup!` ou `squash!` também passam.
- **pre-push:** bloqueia force-push e remoção da `main`.
