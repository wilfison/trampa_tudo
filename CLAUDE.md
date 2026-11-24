# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Visão geral

TrampaTudo: app Rails 8.1 onde usuários postam vagas de emprego e se candidatam a vagas de outros, com layout simples no estilo fórum. O projeto está no início da etapa 1: já existem os models de localização (`Municipality`, `Locality`, com seed de Prainha/PA), mas ainda não há usuários, vagas nem controllers próprios.

`docs/plano.md` descreve a ideia inicial e as etapas planejadas (MVP → verificação de e-mail e proteção contra abuso → contato → categorias/busca → admin completo → login Google; deploy por último). **É um guia, não uma especificação:** nenhuma decisão de lá é final e qualquer uma pode mudar antes da implementação. Confirme com o usuário antes de tratar algo do plano como requisito fechado.

## Comandos

```sh
bin/setup --skip-server        # bundle, yarn, db:prepare (idempotente)
bin/dev                        # foreman com Procfile.dev: web, js (esbuild), css (sass+postcss), jobs (Solid Queue)
bin/rails test                 # testes (Minitest)
bin/rails test test/models/user_test.rb:12   # um arquivo / um teste pela linha
bin/rails test:system          # testes de sistema (Capybara + Selenium)
bin/rubocop                    # estilo Ruby (rubocop-rails-omakase)
bin/haml-lint                  # estilo dos templates HAML (.haml-lint.yml)
bin/ci                         # pipeline local completa (config/ci.rb): rubocop, haml-lint, bundler-audit, yarn audit, brakeman, testes, seeds
```

Ao rodar `bin/dev` em background, encerre também os processos filhos (`nodemon`, `esbuild`) ao terminar: eles sobrevivem à morte do foreman.

## Configuração e banco

- PostgreSQL roda em container Docker em `127.0.0.1:5432`.
- Credenciais vêm de `TT_DATABASE_HOST`, `TT_DATABASE_PORT` (opcional, padrão 5432), `TT_DATABASE_USERNAME` e `TT_DATABASE_PASSWORD`, lidas do `.env` (gitignored; modelo em `.env.example`) pela gem `dotenv`, carregada só em development/test.
- `config/app_config.rb` (`AppConfig.fetch` / `fetch_with_default`) lê a variável de ENV e, se ausente, cai em `Rails.application.credentials` pelo caminho indicado (ex.: `:database, :host`); levanta `KeyError` se nenhum existir. Use esse helper para novas configurações sensíveis. Ele é carregado em `config/application.rb` antes do Rails, por isso funciona no ERB do `database.yml`.
- Multi-database: em development há `primary` (`trampa_tudo_development`), `queue` (Solid Queue, `db/queue_migrate`/`queue_schema.rb`) e `cable` (Solid Cable). Production adiciona `cache` (Solid Cache). Test usa um único banco (`trampa_tudo_test`).
- Solid Queue é o adapter de Active Job em development e production; em produção roda dentro do Puma (`SOLID_QUEUE_IN_PUMA`, deploy via Kamal em `config/deploy.yml`).

## Frontend

Templates em HAML (`haml-rails`): os generators já criam `.haml`. ERB só para formatos não HTML, como `pwa/manifest.json.erb`. O haml-lint também roda o RuboCop no Ruby embutido nos templates, com o `.rubocop.yml` do projeto.

jsbundling (esbuild) + cssbundling (sass + autoprefixer), saída em `app/assets/builds/` servida pelo Propshaft. Bootstrap 5 + Bootstrap Icons via npm (`app/assets/stylesheets/application.bootstrap.scss`), Turbo + Stimulus em `app/javascript/`. Os avisos de depreciação do sass vêm do próprio Bootstrap e podem ser ignorados.

## Git

- Só crie branch quando o usuário pedir. Sem pedido, trabalhe na branch atual.

## Git hooks (Overcommit)

Configurados em `.overcommit.yml`. Depois de alterar esse arquivo, rode `bundle exec overcommit --sign`.

- pre-commit: RuboCop e haml-lint (ambos só em linhas alteradas) e espaço em branco no fim da linha.
- commit-msg: Conventional Commits obrigatório, `<tipo>(<escopo>): <descrição>`, com tipos `build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test`. Assunto até 75 colunas, corpo até 150.
- pre-push: bloqueia force-push e remoção da `main`.
