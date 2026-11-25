# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Visão geral

TrampaTudo: app Rails 8.1 onde usuários postam vagas de emprego e se candidatam a vagas de outros, com layout simples no estilo fórum. A etapa 1 (MVP) está concluída: localização (`Municipality`, `Locality`, com seed de Prainha/PA), usuários (login, cadastro, perfil), vagas (`JobPosting`, CRUD só do dono, lista na home) e candidaturas (`JobApplication`, em um clique, com lista de candidatos para o dono). A etapa 2 está em andamento: já há verificação de e-mail por código de 6 dígitos (`User::EmailVerification`, `EmailVerificationsController`) e o gate `RequiresCompleteProfile` (`require_complete_profile only:`), que exige e-mail confirmado e celular para publicar vaga e se candidatar; `rate_limit` em vaga e candidatura; e o admin mínimo em `/admin` (`Admin::BaseController`: remover vaga, suspender e reativar conta).

`docs/plano.md` descreve a ideia inicial e as etapas planejadas (MVP → verificação de e-mail e proteção contra abuso → contato → categorias/busca → admin completo → login Google; deploy por último). **É um guia, não uma especificação:** nenhuma decisão de lá é final e qualquer uma pode mudar antes da implementação. Confirme com o usuário antes de tratar algo do plano como requisito fechado.

## Comandos

```sh
bin/setup --skip-server        # bundle, yarn, db:prepare (idempotente)
bin/dev                        # foreman com Procfile.dev: web, js (esbuild), css (sass), css_prefix (postcss), jobs (Solid Queue)
bin/suite [CAMINHOS] [--fail-fast]           # testes (Minitest); imprime só o total e as falhas (log em tmp/suite.log)
bin/suite test/models/user_test.rb:12        # um arquivo / um teste pela linha
bin/rails test:system          # testes de sistema (Capybara + Selenium, Chrome headless; remendo do reset em test/application_system_test_case.rb)
bin/lint-changed [-a]          # RuboCop + haml-lint nos arquivos alterados (falha se não houver nenhum)
bin/rubocop                    # estilo Ruby (rubocop-rails-omakase)
bin/haml-lint                  # estilo dos templates HAML (.haml-lint.yml)
yarn lint [--fix]              # ESLint em app/javascript e nos *.config.mjs (eslint.config.mjs, com o Prettier como regra)
yarn format / format:check     # Prettier no JS e no SCSS (.prettierrc: aspas simples, sem ponto e vírgula, 100 colunas)
bin/ci                         # pipeline local completa (config/ci.rb): rubocop, haml-lint, eslint, prettier, bundler-audit, yarn audit, brakeman, testes, seeds
bin/rails dev:usuario_teste[sem_celular]     # cria User de dev (com celular por padrão); JSON {email, senha, usuario_id, perfil, localidade}
bin/rails dev:info             # localidades com ids, contagens e usuários de dev do banco de dev
bin/rails "admin:promover[email]"            # dá o papel de admin (admin:rebaixar tira); não há tela para isso
```

Em test o cache é `:null_store` e o `rate_limit` nunca dispara: para testar um limite, envolva os pedidos em `with_rate_limit_counting` (`test/test_helpers/rate_limit_test_helper.rb`).

Ao rodar `bin/dev` em background, encerre também os processos filhos (`esbuild`, `sass`, `postcss`) ao terminar: eles sobrevivem à morte do foreman.

### Navegador

Para verificar tela, use sempre `bin/dev-browser` (playwright-cli, skill em `.claude/skills/playwright-cli`). Nada de passo manual (`rails server`, criar usuário, login digitado).

```sh
bin/dev-browser up                   # sobe o servidor na porta 3000 (ou reinicia o que já roda), cria usuário de dev e loga
bin/dev-browser up --sem-celular     # loga com conta sem celular (perfil incompleto)
bin/dev-browser up --visivel         # igual, com a janela do navegador aberta (padrão é headless)
bin/dev-browser up --limpar-mail     # também esvazia a caixa do MailHog
bin/dev-browser goto /perfil         # abre um caminho do app
bin/dev-browser shot nome-da-tela    # salva tmp/screenshots/nome-da-tela.png
bin/dev-browser text '.page-title'   # textContent de cada elemento (confere texto sem screenshot)
bin/dev-browser eval 'expr JS'       # só o resultado em JSON
bin/dev-browser mail [N] [--todos]   # últimos N e-mails do usuário logado (--todos: de qualquer um), decodificados
bin/dev-browser mail espera [SEG]    # aguarda e-mail novo do usuário (padrão 30s) e imprime os que chegaram
bin/dev-browser mail codigo          # aguarda e-mail novo e imprime só o código de 6 dígitos (--ultimo: sem esperar)
bin/dev-browser mail link            # aguarda e-mail novo e imprime só os links (goto aceita a URL completa)
bin/dev-browser bullet               # avisos do Bullet (N+1, eager load sem uso) desde o up; goto e shot avisam quando surgem
bin/dev-browser down                 # mostra os avisos do Bullet, fecha o navegador, derruba só o servidor que ele subiu e limpa tmp/screenshots
```

- Depois do `up`, `playwright-cli click/fill/snapshot` normal.
- E-mail: rode `mail espera`, `mail codigo` ou `mail link` logo depois da ação que envia; eles esperam o `deliver_later` e avançam uma marca, então cada chamada devolve um e-mail novo, nunca o da anterior. Para reler o último, use `mail` ou `--ultimo`.
- Aviso do Bullet em código da tarefa: corrija antes de fechar. Em test, N+1 falha o teste de integração (`Bullet.raise`), mas o Bullet só vê N+1 com 2 ou mais registros: teste de tela que lista ou percorre associação precisa deles.
- Com o `bin/dev` no ar, os jobs (e-mails com `deliver_later`) rodam no processo `jobs` do foreman, que o `up` não recarrega. Mudou config ou mailer: reinicie o `bin/dev` antes de conferir e-mail.

### Ler banco de dev

Leitura (contagem, id, exemplo, schema): `bin/query` (atalho da skill `gkg:rails-query`). Só leitura, volta JSON. Não use `bin/rails runner '...'` para isso; `runner` só para criar ou mudar dado de teste.

```sh
bin/query 'User.count'
bin/query --sql 'SELECT locality_id, COUNT(*) FROM users GROUP BY locality_id'
bin/query schema users
```

### Shell (zsh)

O Bash roda em zsh. Duas armadilhas:

- `echo ===` quebra com "== not found" (o zsh expande `=cmd`). Use `echo "==="`.
- Glob sem match aborta o comando (`grep --include=*.rb`). Padrão para o programa vai entre aspas (`--include='*.rb'`); glob para o shell começa com `setopt nullglob;`.

## Configuração e banco

- PostgreSQL roda em container Docker em `127.0.0.1:5432`.
- Credenciais vêm de `TT_DATABASE_HOST`, `TT_DATABASE_PORT` (opcional, padrão 5432), `TT_DATABASE_USERNAME` e `TT_DATABASE_PASSWORD`, lidas do `.env` (gitignored; modelo em `.env.example`) pela gem `dotenv`, carregada só em development/test.
- E-mail em development vai por SMTP para o MailHog (container Docker, SMTP em `localhost:1025`, interface em http://localhost:8025), que captura sem entregar. `TT_SMTP_ADDRESS`/`TT_SMTP_PORT` trocam o endereço.
- Em production, o boot também exige `TT_APP_HOST` (host dos links nos e-mails) e `TT_MAILER_FROM` (remetente), ou `credentials.app.host` / `credentials.mailer.from`. Development e test usam valores fixos nos arquivos de ambiente.
- `config/app_config.rb` (`AppConfig.fetch` / `fetch_with_default`) lê a variável de ENV e, se ausente, cai em `Rails.application.credentials` pelo caminho indicado (ex.: `:database, :host`); levanta `KeyError` se nenhum existir. Use esse helper para novas configurações sensíveis. Ele é carregado em `config/application.rb` antes do Rails, por isso funciona no ERB do `database.yml`.
- Multi-database: em development há `primary` (`trampa_tudo_development`), `queue` (Solid Queue, `db/queue_migrate`/`queue_schema.rb`) e `cable` (Solid Cable). Production adiciona `cache` (Solid Cache). Test usa um único banco (`trampa_tudo_test`).
- Solid Queue é o adapter de Active Job em development e production; em produção roda dentro do Puma (`SOLID_QUEUE_IN_PUMA`, deploy via Kamal em `config/deploy.yml`).

## Frontend

Templates em HAML (`haml-rails`): os generators já criam `.haml`. ERB só para formatos não HTML, como `pwa/manifest.json.erb`. O haml-lint também roda o RuboCop no Ruby embutido nos templates, com o `.rubocop.yml` do projeto.

jsbundling + cssbundling, saída em `app/assets/builds/` servida pelo Propshaft:

- JS: `yarn build` roda o `esbuild.config.mjs` (entrada `app/javascript/application.js`, minifica só com `RAILS_ENV=production`; `--watch` no `bin/dev`).
- CSS: `yarn build:css` compila o sass em `tmp/css/application.css` (com `--quiet-deps`, que cala os avisos do Bootstrap) e o autoprefixer (postcss) grava em `app/assets/builds/application.css`. No `bin/dev` cada etapa tem o próprio `--watch`.
- Bootstrap 5 + Bootstrap Icons via npm (`app/assets/stylesheets/application.bootstrap.scss`, com as classes do projeto em `parts/`), Turbo + Stimulus em `app/javascript/`.

Views usam os componentes `ui.*` (`app/components/ui/`, helper `ui`): regras, catálogo e como criar um novo em `docs/componentes-ui.md`.

## Comentários no código

- Só comente o que o código não diz sozinho: o porquê de uma decisão, uma armadilha ou uma restrição externa (ex.: "o Turbo não segue redirect para `tel:`").
- Não comente o que o nome do método ou a própria linha já explicam, nem narre o passo a passo ou repita o que está nos testes.
- Na dúvida, prefira um nome melhor a um comentário.

## Git

- Só crie branch quando o usuário pedir. Sem pedido, trabalhe na branch atual.
- Só faça commit quando o usuário pedir. Ao terminar uma tarefa, deixe as mudanças no working tree e sugira a mensagem do commit.

## Hook do Claude Code

`.claude/hooks/lint-on-save.sh` (PostToolUse em Edit/Write) corrige o arquivo recém gravado: `rubocop -A` em Ruby, `haml-lint -a` em HAML, `eslint --fix` em `.js`/`.mjs` e `prettier --write` em `.scss`/`.css`. Só o que o auto-correct não resolveu volta como `additionalContext`; o hook nunca bloqueia a edição.

## Git hooks (Overcommit)

Configurados em `.overcommit.yml`. Depois de alterar esse arquivo, rode `bundle exec overcommit --sign`.

- pre-commit: RuboCop e haml-lint (ambos só em linhas alteradas), ESLint nos JS alterados e espaço em branco no fim da linha. O `include` do Overcommit não expande chaves (`*.{js,mjs}`): use um padrão por extensão.
- commit-msg: Conventional Commits obrigatório, `<tipo>(<escopo>): <descrição>`, com tipos `build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test`. Assunto até 75 colunas, corpo até 150.
- pre-push: bloqueia force-push e remoção da `main`.
