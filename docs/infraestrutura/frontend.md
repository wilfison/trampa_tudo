---
type: Configuration
title: Frontend e assets
description: Templates HAML, Bootstrap 5 com Bootstrap Icons, Turbo e Stimulus, compilados por esbuild, sass e postcss e servidos pelo Propshaft.
resource: ../../app/assets/
tags: [frontend]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-28T18:00:00Z
sources:
  - resource: ../../package.json
  - resource: ../../Procfile.dev
  - resource: ../../esbuild.config.mjs
---

# Templates

Templates em HAML (`haml-rails`): os generators já criam `.haml`. ERB só para formatos não HTML, como `pwa/manifest.json.erb`. As views usam os componentes `ui.*`; regras e catálogo em [componentes de UI](../componentes-ui.md).

# Build

jsbundling + cssbundling, com saída em `app/assets/builds/` servida pelo Propshaft.

| Parte | Comando | O que faz |
|---|---|---|
| JS | `yarn build` | roda o `esbuild.config.mjs`: entrada `app/javascript/application.js`; minifica só com `RAILS_ENV=production` |
| CSS (etapa 1) | `yarn build:css:compile` | sass de `application.bootstrap.scss` para `tmp/css/application.css`, com `--quiet-deps` para calar os avisos do Bootstrap |
| CSS (etapa 2) | `yarn build:css:prefix` | autoprefixer (postcss) grava `app/assets/builds/application.css` |
| CSS completo | `yarn build:css` | as duas etapas |

No `bin/dev`, cada etapa tem o próprio `--watch` (processos `js`, `css` e `css_prefix` do `Procfile.dev`).

# Bibliotecas

- Paginação com o gem `pagy` (43): 20 por página, nav do Bootstrap pelo componente `ui.pagination`, textos pelo I18n do Rails (`config/initializers/pagy.rb`). Página além da última levanta `Pagy::RangeError`, que o `ApplicationController` redireciona para a última página, com os mesmos parâmetros. As listas paginadas ordenam com `id` de desempate (`recent`), porque OFFSET sobre `created_at` repetido repete ou pula registros.
- Bootstrap 5 e Bootstrap Icons via npm, importados em `app/assets/stylesheets/application.bootstrap.scss`; as classes do projeto ficam em `app/assets/stylesheets/parts/` (`_animations`, `_buttons`, `_layout`, `_site`, `_admin`, `_jobs`, `_miscs`, `_notification`).
- Turbo e Stimulus em `app/javascript/`. Os controllers Stimulus usados são `destroy-confirm` (modal de exclusão), `color-mode` (menu de tema) e `install-banner` (faixa de instalar o app); o `hello` do generator ainda está registrado em `controllers/index.js`, sem uso. `app/javascript/pwa.js` registra o service worker e guarda o prompt de instalação ([PWA](../funcionalidades/pwa.md)). Não há rails-ujs: confirmação usa `data-turbo-confirm`.

# Content Security Policy

A política fica em `config/initializers/content_security_policy.rb` e vale em todos os ambientes: só o que o próprio app serve (`'self'`), mais `data:` em imagem (ícones SVG do CSS do Bootstrap).

- **Script ou estilo inline precisa de nonce**: `javascript_tag nonce: true`, como o script de modo de cor em `layouts/_head`. Sem nonce o navegador bloqueia. Atributo `style` e `onclick` no HTML não têm como levar nonce: use classe e controller Stimulus.
- **Nonce por sessão**, guardado em `session[:csp_nonce]`: no Turbo Drive vale a política da primeira página, e um nonce novo a cada pedido bloquearia os scripts das seguintes. O `request.session.id` do gerador do Rails vem vazio para quem ainda não tem cookie.
- **JSON-LD** (`type="application/ld+json"`) não é executado e não precisa de nonce.
- **Sem `form-action`**: o [contato](../dominio/candidatura.md#contato) é um POST que redireciona para `tel:` ou `wa.me`, e o Chrome aplica `form-action` ao destino do redirect.
- **Recurso de outro domínio** (fonte, script, imagem) exige incluir a origem na política.
- Teste: `test/integration/content_security_policy_test.rb`.

# Tema e layout

- **Paleta**: `parts/_theme.scss` troca as variáveis do Bootstrap (cores, cinzas, raio, espaçamento de botão e campo) e entra entre `bootstrap/scss/functions` e o resto do Bootstrap. Cor nova ou ajuste de tom vai lá, nunca em hex solto nas outras partes. O `danger` (rosa) é também a cor da ação principal: Candidatar-se e o Buscar da home.
- **Mobile first**: o CSS base é o do celular, e o desktop entra por `media-breakpoint-up`. No celular a navegação fica na barra inferior fixa (`layouts/_bottom_nav`, some do `md` para cima) e o topo (`layouts/_header`) mostra só a marca e a conta; no desktop os links vão para o topo. O helper `nav_link` marca a página atual.
- **Modo escuro**: a API de color modes do Bootstrap 5.3 (`data-bs-theme` no `<html>`). O menu de tema do topo (`layouts/_color_mode_menu`, controller `color-mode`) oferece Sistema (padrão), Claro e Escuro; a escolha fica no `localStorage` (`color-mode`), e Sistema segue o `prefers-color-scheme`, inclusive quando ele muda com a página aberta. Um script inline no `<head>` aplica o modo antes do CSS, para a página não piscar, com a mesma regra de `app/javascript/color_mode.js`. O escuro usa cinzas neutros (`$*-dark` em `parts/_theme.scss`, como no labvida).
- **Cores por variável**: cor que muda com o modo vai por `var(--bs-*)` ou pelas `--tt-*` de `parts/_color_modes.scss` (`--tt-surface` para card, campo, menu e barras; `--tt-input-border` para borda de campo), nunca por variável Sass fixa (`$white`, `$gray-*`). Logo com versão por fundo usa as classes `logo-on-light` e `logo-on-dark`.
- **Hero**: a home preenche `content_for :hero`, que o layout põe fora do `main.container`, de borda a borda.
- **Lista de vagas**: `.list-group.job-list` com o partial `job_postings/_list_item` desenha cada vaga como um card clicável inteiro (`stretched-link`); do `lg` para cima são duas colunas. As listas do admin seguem como `list-group-flush` dentro de um card.
- **Admin**: layout próprio (`layouts/admin`) com sidebar `offcanvas-md` em vez da barra inferior; ver [admin](../funcionalidades/admin.md#layout).
- **Filtros de `/vagas`**: no celular os selects ficam num collapse aberto pelo botão "Filtros" (já aberto quando há filtro ativo); do `md` para cima ficam sempre visíveis.

# Marca

Os arquivos da marca ficam em `app/assets/images/brand/` (use com `image_tag "brand/<arquivo>"`). Não edite à mão: eles e os ícones de `public/` são gerados por [bin/marca](../desenvolvimento/marca.md) a partir das bases em `design/marca/`. Qual versão usar em cada lugar, cores, tamanhos e o que evitar estão no [guia da marca](../guia-da-marca.md).

O modo claro e o escuro trocam no navegador sem recarregar a página, então todo logo vai em par: a versão de fundo claro com a classe `logo-on-light` e a de fundo escuro (`-negativo` ou `-mono-branco`) com `logo-on-dark`. As regras ficam em `parts/_color_modes.scss`.

Em `public/`: `icon.svg` (favicon), `favicon.ico` (16, 32 e 48 px), `apple-touch-icon.png` (180 px), `icon.png`, `icon-maskable.png` (512 px), `icon-192.png` e `icon-maskable-192.png` (192 px), do [manifest PWA](../funcionalidades/pwa.md#manifest). E-mail não mostra SVG: logo em mailer precisa de PNG.

# Estilo do código

ESLint (`eslint.config.mjs`, com o Prettier como regra) no JS, e Prettier (`.prettierrc`: aspas simples, sem ponto e vírgula, 100 colunas) no JS e no SCSS. Ver [qualidade](../desenvolvimento/qualidade.md).
