---
type: Configuration
title: Frontend e assets
description: Templates HAML, Bootstrap 5 com Bootstrap Icons, Turbo e Stimulus, compilados por esbuild, sass e postcss e servidos pelo Propshaft.
resource: ../../app/assets/
tags: [frontend]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T20:00:00Z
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
- Bootstrap 5 e Bootstrap Icons via npm, importados em `app/assets/stylesheets/application.bootstrap.scss`; as classes do projeto ficam em `app/assets/stylesheets/parts/` (`_animations`, `_buttons`, `_layout`, `_miscs`, `_notification`).
- Turbo e Stimulus em `app/javascript/`. O único controller Stimulus usado é o `destroy-confirm`, do modal de exclusão; o `hello` do generator ainda está registrado em `controllers/index.js`, sem uso. Não há rails-ujs: confirmação usa `data-turbo-confirm`.

# Estilo do código

ESLint (`eslint.config.mjs`, com o Prettier como regra) no JS, e Prettier (`.prettierrc`: aspas simples, sem ponto e vírgula, 100 colunas) no JS e no SCSS. Ver [qualidade](../desenvolvimento/qualidade.md).
