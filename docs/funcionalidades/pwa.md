---
type: Feature
title: PWA (app instalável e página offline)
description: Manifest e service worker do Rails servidos em /manifest.json e /service-worker.js; o service worker só guarda a página offline, e uma faixa nas telas do celular convida a instalar o app.
resource: ../../app/views/pwa/service-worker.js
tags: [frontend, pwa]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T23:30:00Z
sources:
  - resource: ../../app/views/pwa/manifest.json.erb
  - resource: ../../app/views/pwa/service-worker.js
  - resource: ../../app/javascript/pwa.js
  - resource: ../../app/javascript/controllers/install_banner_controller.js
  - resource: ../../app/views/layouts/_install_banner.html.haml
  - resource: ../../public/offline.html
---

# Visão geral

O app pode ser instalado no celular como PWA: abre em janela própria, sem a barra do navegador, com o ícone da marca. É a primeira parte da etapa 7 do [plano](../plano.md); as [notificações](notificacoes.md) vieram depois.

# Rotas

| URL | Atende | O que é |
|---|---|---|
| `/manifest.json` | `rails/pwa#manifest` | `app/views/pwa/manifest.json.erb`: nome, cores, ícones e atalhos |
| `/service-worker.js` | `rails/pwa#service_worker` | `app/views/pwa/service-worker.js` |
| `/offline.html` | arquivo de `public/` | página mostrada sem conexão |

O `link rel="manifest"` fica em `layouts/_head`, então vale também no admin.

# Manifest

- `id` e `scope` em `/`, `start_url` na home, `display: standalone`, `lang: pt-BR`.
- Ícones de 192 e 512 px, comuns e maskable, e o `icon.svg`. O Chrome só oferece instalar com os de 192 e 512. Todos são gerados por [bin/marca](../desenvolvimento/marca.md); não edite à mão.
- `theme_color` e `background_color` são as cores da marca ([guia da marca](../guia-da-marca.md)). O `theme-color` da barra do navegador, que segue o modo claro ou escuro, fica no `<meta>` do head.
- `shortcuts` (atalhos do ícone, ao segurar o dedo): "Ver vagas" e "Publicar vaga", com os helpers de rota no ERB.

# Service worker

Guarda em cache **só** `/offline.html` e `/icon.svg` (cache `tt-offline-v<N>`). Nas navegações GET busca na rede e, sem rede, devolve a página offline (um POST sem rede fica com a página de erro do navegador, que oferece reenviar o formulário); o `/icon.svg` também vem da rede e, sem ela, do cache. O resto (CSS, JS, imagens, pedidos do Turbo) passa direto, sem cache.

- **Por que nada mais vai para o cache**: as páginas têm dados do usuário (perfil, candidatos, telefone pelo contato), e um aparelho compartilhado não pode guardá-las.
- **Mudou a página offline ou a lista do cache**: suba a versão em `CACHE`. Mudar só o `offline.html` não chega a quem já tem o service worker: o navegador só o reinstala (e refaz o cache) quando o próprio `service-worker.js` muda. O `activate` apaga os caches de outras versões. O precache pede os arquivos com `cache: 'reload'`, que pula o cache HTTP: em produção o `public/` vai com `max-age` de um ano, e sem isso a versão nova guardaria a página antiga.
- `public/offline.html` não carrega nada do app: CSS inline, sem JS, logo por `/icon.svg` (que está no cache). Fica em `public/`, fora da CSP do Rails. O service worker a devolve no endereço que falhou, então "Tentar de novo" (`href=""`) recarrega a própria página pedida, não a home.
- Registrado por `app/javascript/pwa.js` no `load` da página, com escopo `/`. Sem suporte, o app funciona igual, só não instala.
- Também recebe o **push**: o `push` mostra a notificação e o `notificationclick` abre o caminho do aviso ([notificações](notificacoes.md#no-navegador)).

# Faixa "Instalar o app"

`layouts/_install_banner` fica em todas as telas do layout `application` (o admin não tem), logo acima da navegação inferior. Começa com `hidden` e o controller Stimulus `install-banner` decide se mostra e em qual modo:

| Situação | O que aparece |
|---|---|
| Não é celular (desktop, tablet, iPad) | nada |
| App já aberto como instalado (`display-mode: standalone`) | nada |
| Dispensada ("Agora não", o X) há menos de 30 dias | nada |
| iPhone, no navegador embutido de app (Instagram, Facebook, Line), que não tem "Adicionar à Tela de Início" | nada |
| iPhone (nenhum navegador lá tem o evento, todos usam o WebKit) | instrução: Compartilhar e "Adicionar à Tela de Início" |
| Celular Android em que o navegador ofereceu instalar (`beforeinstallprompt`: Chrome, Samsung Internet, Edge) | texto e botão "Instalar", que abre o prompt nativo |
| Outros navegadores | nada |

- **Só celular**, pelo user agent (`isPhone` em `pwa.js`): `iPhone`/`iPod`, ou `Android` com `Mobile`, que o Android só põe no celular. O limite é do convite, não da instalação: o manifest vale para o site todo, e o Chrome e o Edge do desktop ainda mostram o próprio ícone de instalar na barra de endereço.
- O `pwa.js` chama `preventDefault()` no `beforeinstallprompt` em qualquer aparelho, então o tablet Android também perde a mini-barra de instalar do Chrome; só o celular guarda o evento para a faixa.
- Celular deitado passa da largura `md`, onde a navegação inferior some: lá a faixa desce até a borda.
- **A faixa não cobre o fim da página**: ela é fixa, e o body reserva espaço para ela (`body:has(.site-install-banner:not([hidden]))` em `parts/_site`). A altura muda com o texto e ao girar o celular (de 62 a 103 px), então o controller a mede com `ResizeObserver` e publica em `--tt-install-banner-height` no `<html>`.

- A dispensa fica no `localStorage` (`install-banner-dismissed-at`, por `app/javascript/dismissal.js`, que o convite do push também usa), por navegador, sem nada no servidor.
- **O evento fica fora do controller**: o `beforeinstallprompt` chega uma vez por carga de página, e o Turbo troca o `<body>` a cada navegação. O `pwa.js` guarda o evento e avisa por `pwa:installable`; o controller lê o estado a cada `connect`. Por isso a faixa continua nas páginas seguintes.
- O prompt nativo só pode ser usado uma vez. Depois de "Instalar", a faixa some. Recusar no prompt (`userChoice` com `dismissed`) vale como "Agora não" e grava a dispensa: sem isso, o navegador manda outro evento na carga seguinte e a faixa voltaria toda vez.
- Instalado pelo menu do navegador, e não pela faixa: o `appinstalled` limpa o evento guardado e avisa por `pwa:installable`, e a faixa some.

# Testes e verificação

- `test/controllers/pwa_controller_test.rb`: manifest, ícones existentes em `public/` e service worker. `test/controllers/layout_navigation_test.rb`: `link rel=manifest` e a faixa fora do admin.
- `test/system/install_banner_test.rb` tem uma classe por aparelho (Android, iPhone, desktop), cada uma com o Chrome emulando o user agent (`add_emulation`) e um driver de **nome próprio** (`options: { name: }`): o Capybara guarda a sessão pelo nome, e com o mesmo nome as classes dividiriam o navegador da primeira.
- O teste simula o `beforeinstallprompt` com um `Event` comum, um `prompt()` falso e o `userChoice` escolhido (`offer_install(outcome:)`). O Chrome headless às vezes manda o evento de verdade (o manifest e o service worker são válidos em `localhost`), inclusive emulando iPhone, então os testes não contam com a faixa escondida no início.
- Na tela: o navegador do `bin/dev-browser` é de desktop, então a faixa não aparece nele. Para ver o celular, abra um contexto novo com `playwright-cli run-code` (`page.context().browser().newContext({ userAgent, viewport, isMobile: true })`), dispare o mesmo evento simulado com `evaluate` e salve o `screenshot` em `tmp/screenshots/`. Para o modo offline, use `playwright-cli run-code` com `page.context().setOffline(true)` e navegue.
- O prompt nativo e o ícone na tela inicial só dá para conferir num celular de verdade, em HTTPS (depois do deploy) ou por um túnel.
