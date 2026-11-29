# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Visão geral

Trampa Tudo: app Rails 8.1 onde usuários postam vagas de emprego e se candidatam a vagas de outros, com layout simples no estilo fórum. A etapa 1 (MVP) está concluída: localização (`Municipality`, `Locality`, com seed de Prainha/PA), usuários (login, cadastro, perfil), vagas (`JobPosting`, CRUD só do dono, lista na home) e candidaturas (`JobApplication`, em um clique, com lista de candidatos para o dono). A etapa 2 está em andamento: já há verificação de e-mail por código de 6 dígitos (`User::EmailVerification`, `EmailVerificationsController`) e o gate `RequiresCompleteProfile` (`require_complete_profile only:`), que exige e-mail confirmado e celular para publicar vaga e se candidatar; `rate_limit` em vaga e candidatura; o admin mínimo em `/admin` (`Admin::BaseController`: remover vaga, suspender e reativar conta); e a LGPD básica (`/termos` e `/privacidade` com aceite no cadastro, exclusão da conta em `DELETE /perfil`). Com isso a etapa 2 está concluída. A etapa 3 também está concluída: ciclo de vida da vaga (`deadline_on`, `closed_at`, scope `open`, encerrar e renovar, `/minhas-vagas` e `/minhas-candidaturas`) e contato do dono com o candidato (`POST /candidaturas/:id/contato`, `JobApplicationContactsController`, redirect para `tel:` ou `wa.me` com contador de tentativas). Da etapa 4 já existem as categorias (`Category` com slug na URL, `job_postings.category_id` obrigatório, home em seções por categoria e `/categorias/:slug`); as listas paginam com `pagy` (20 por página, componente `ui.pagination`); `/vagas` (`job_postings#index`) tem busca full-text (`search_vector` com `unaccent`, preenchido no `before_save`) e filtros (`JobPosting::Filter`); a vaga tem slug na URL (`to_param` `id-titulo`, 301 para a canônica), meta tags e JSON-LD `JobPosting` (partial `job_postings/_seo`). Com isso a etapa 4 está concluída (o sitemap fica para o deploy). Da etapa 5 já existem busca e filtros no admin (`JobPosting::AdminFilter` com filtro por autor em `/admin/vagas`; estado da conta e contagem de vagas em `/admin/usuarios`), o encerramento de vaga pelo admin (`closed_by_admin`, com o motivo da lista da denúncia; o dono não reabre nem vê mais os candidatos), o CRUD de categorias (`Admin::CategoriesController`), as denúncias (`Report`, `/vagas/:id/denuncia`, fila em `/admin/denuncias`) e o painel com layout próprio (`layouts/admin`, sidebar), home de resumos (`Admin::Dashboard`) e tela da vaga em `/admin/vagas/:id`, onde fica a moderação; com a trilha de auditoria (`AuditEvent`), a etapa 5 está concluída. A etapa 6 (login com Google) também: OmniAuth (`config/initializers/omniauth.rb`, desligado sem `TT_GOOGLE_CLIENT_ID`/`SECRET`), model `Identity`, conta sem senha (`password_set?`), "Concluir cadastro" em `/cadastro/google` e vínculo pelo login com senha ou pelo perfil (`/perfil/google`), sempre com a senha. Na verificação, nunca o Google real: em test o OmniAuth roda em modo de teste e em development há `TT_GOOGLE_MOCK` ([login com Google](docs/funcionalidades/login-com-google.md)). A etapa 7 (PWA e notificações) está em andamento: o PWA está feito (`/manifest.json` e `/service-worker.js` do `rails/pwa`, service worker que só guarda `public/offline.html`, faixa "Instalar o app", só no celular, com `app/javascript/pwa.js` e o controller `install-banner`; ver [PWA](docs/funcionalidades/pwa.md)); as notificações por e-mail também (`JobPostingMailer` e `JobApplicationMailer`, `NotifyApplicantsOfClosureJob` e o job diário `JobPostingDeadlineNotificationsJob`, que confere o estado de novo na hora do envio; ver [notificações](docs/funcionalidades/notificacoes.md)); o push também (Web Push com o módulo `Vapid`, que lê as credentials em production e o ENV `TT_VAPID_*` em dev e test; `PushSubscription` presa à sessão; a regra de cada aviso numa classe `Notification::*`, usada pelo e-mail e pelo `PushNotificationJob`); faltam as preferências.

`docs/plano.md` descreve a ideia inicial e as etapas planejadas (MVP → verificação de e-mail e proteção contra abuso → contato → categorias/busca → admin completo → login Google → PWA e notificações; deploy por último). **É um guia, não uma especificação:** nenhuma decisão de lá é final e qualquer uma pode mudar antes da implementação. Confirme com o usuário antes de tratar algo do plano como requisito fechado.

## Documentação

A documentação do projeto fica em [docs/](docs/), num bundle OKF. Use a skill `okf:okf` para buscar (`search`), validar (`curate`) e atualizar (`maintain`) a documentação.

## Comandos

Lista completa em [ambiente local](docs/desenvolvimento/ambiente-local.md), [testes](docs/desenvolvimento/testes.md) e [qualidade](docs/desenvolvimento/qualidade.md). Os do dia a dia:

```sh
bin/setup --skip-server        # bundle, yarn, db:prepare (idempotente)
bin/dev                        # foreman: web, js, css, css_prefix, jobs
bin/suite [CAMINHOS] [--fail-fast]           # testes; imprime só o total e as falhas (log em tmp/suite.log)
bin/rails test:system          # testes de sistema
bin/lint-changed [-a]          # RuboCop + haml-lint nos arquivos alterados
bin/ci                         # pipeline local completa (config/ci.rb)
```

- Para testar um `rate_limit`, envolva os pedidos em `with_rate_limit_counting`: em test o cache é `:null_store` e o limite nunca dispara ([limites de uso](docs/funcionalidades/limites-de-uso.md)).
- Ao rodar `bin/dev` em background, encerre também os processos filhos (`esbuild`, `sass`, `postcss`) ao terminar: eles sobrevivem à morte do foreman.

### Navegador

Para verificar tela, use sempre `bin/dev-browser` (playwright-cli, skill em `.claude/skills/playwright-cli`). Nada de passo manual (`rails server`, criar usuário, login digitado). Comandos, leitura de e-mail do MailHog e Bullet em [dev-browser](docs/desenvolvimento/dev-browser.md).

- Fluxo: `bin/dev-browser up [--sem-celular]`, depois `playwright-cli click/fill/snapshot`, `shot`, `mail codigo`; no fim, `bin/dev-browser down`.
- Aviso do Bullet em código da tarefa: corrija antes de fechar. Em test, N+1 falha o teste de integração, mas o Bullet só vê N+1 com 2 ou mais registros: teste de tela que lista ou percorre associação precisa deles.
- Mudou config ou mailer com o `bin/dev` no ar: reinicie o `bin/dev` antes de conferir e-mail (o processo `jobs` não recarrega).

### Ler banco de dev

Leitura (contagem, id, exemplo, schema): `bin/query` (atalho da skill `gkg:rails-query`), só leitura, volta JSON. Não use `bin/rails runner '...'` para isso; `runner` só para criar ou mudar dado de teste. Exemplos em [banco de dados](docs/infraestrutura/banco-de-dados.md#leitura-no-banco-de-dev).

### Shell (zsh)

O Bash roda em zsh: `echo ===` quebra (use `echo "==="`) e glob sem match aborta o comando (padrão para o programa entre aspas; glob para o shell com `setopt nullglob;`). Detalhes em [ambiente local](docs/desenvolvimento/ambiente-local.md#shell-zsh).

## Configuração e banco

Variáveis `TT_*`, `AppConfig`, ambientes e bancos em [configuração](docs/infraestrutura/configuracao.md), [banco de dados](docs/infraestrutura/banco-de-dados.md) e [e-mail](docs/infraestrutura/e-mail.md).

- Configuração sensível nova: leia com `AppConfig.fetch` / `fetch_with_default` (ENV, depois credentials, senão `KeyError`).

## Frontend

HAML (ERB só para formatos não HTML), Bootstrap 5, Turbo e Stimulus; build em [frontend](docs/infraestrutura/frontend.md).

- Views usam os componentes `ui.*` (`app/components/ui/`, helper `ui`): regras, catálogo e como criar um novo em [docs/componentes-ui.md](docs/componentes-ui.md).

## Comentários no código

- Só comente o que o código não diz sozinho: o porquê de uma decisão, uma armadilha ou uma restrição externa (ex.: "o Turbo não segue redirect para `tel:`").
- Não comente o que o nome do método ou a própria linha já explicam, nem narre o passo a passo ou repita o que está nos testes.
- Na dúvida, prefira um nome melhor a um comentário.

## Git

- Só crie branch quando o usuário pedir. Sem pedido, trabalhe na branch atual.
- Só faça commit quando o usuário pedir. Ao terminar uma tarefa, deixe as mudanças no working tree e sugira a mensagem do commit.
- Mensagem em Conventional Commits, `<tipo>(<escopo>): <descrição>`, assunto até 75 colunas e corpo até 150 (cobrado pelo Overcommit). Hooks e tipos aceitos em [qualidade](docs/desenvolvimento/qualidade.md#overcommit-git-hooks).
- Alterou `.overcommit.yml`: rode `bundle exec overcommit --sign`.
