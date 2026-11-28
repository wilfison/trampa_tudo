---
type: Guide
title: Verificação de tela com bin/dev-browser
description: Script que sobe o servidor, cria usuário de dev, loga no playwright-cli, tira screenshot, lê o MailHog e mostra avisos do Bullet.
resource: ../../bin/dev-browser
tags: [dev, testes, e-mail]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-28T18:00:00Z
sources:
  - resource: ../../bin/dev-browser
  - resource: ../../config/environments/development.rb
---

# Visão geral

`bin/dev-browser` concentra o que toda verificação visual repetia: checar a porta, subir o servidor, criar o [usuário de dev](ambiente-local.md#rake-tasks-do-projeto), logar, fotografar e limpar. Usa o `playwright-cli` (skill em `.claude/skills/playwright-cli`) e guarda o estado em `tmp/dev-browser/`. Depois do `up`, os comandos `playwright-cli click/fill/snapshot` funcionam normalmente.

# Comandos

```sh
bin/dev-browser up                   # sobe o servidor na porta 3000 (ou reinicia o que já roda), cria usuário de dev e loga
bin/dev-browser up --sem-celular     # loga com conta sem celular (perfil incompleto)
bin/dev-browser up --visivel         # igual, com a janela do navegador aberta (padrão é headless)
bin/dev-browser up --limpar-mail     # também esvazia a caixa do MailHog
bin/dev-browser up --novo-usuario    # cria outro usuário de dev em vez de reaproveitar o salvo (reaproveita quando o perfil é o mesmo)
bin/dev-browser goto /perfil         # abre um caminho do app (ou URL completa)
bin/dev-browser shot nome-da-tela    # salva tmp/screenshots/nome-da-tela.png
bin/dev-browser text '.page-title'   # textContent de cada elemento (confere texto sem screenshot)
bin/dev-browser eval 'expr JS'       # só o resultado em JSON
bin/dev-browser mail [N] [--todos]   # últimos N e-mails do usuário logado (--todos: de qualquer um), decodificados
bin/dev-browser mail espera [SEG]    # aguarda e-mail novo do usuário (padrão 30s) e imprime os que chegaram
bin/dev-browser mail codigo          # aguarda e-mail novo e imprime só o código de 6 dígitos (--ultimo: sem esperar)
bin/dev-browser mail link            # aguarda e-mail novo e imprime só os links
bin/dev-browser bullet               # avisos do Bullet (N+1, eager load sem uso) desde o up
bin/dev-browser status               # porta, servidor, usuário e página atual
bin/dev-browser down                 # mostra os avisos do Bullet, fecha o navegador, derruba só o servidor que ele subiu e limpa tmp/screenshots
```

Variáveis: `DEV_BROWSER_PORT` (padrão 3000) e `MAILHOG_URL` (padrão http://localhost:8025).

# Servidor

- Se já houver servidor na porta, ele recebe `bin/rails restart` (o Puma recarrega pelo `tmp/restart.txt`) para carregar o código atual, e o `down` não o derruba.
- O servidor subido pelo script roda o Solid Queue dentro do Puma (`SOLID_QUEUE_IN_PUMA`), para os e-mails com `deliver_later` chegarem ao MailHog.
- Com o `bin/dev` no ar, os jobs rodam no processo `jobs` do foreman, que o restart não recarrega: mudou config ou mailer, reinicie o `bin/dev` antes de conferir e-mail ([e-mail](../infraestrutura/e-mail.md)).

# Login com Google

Nada de Google de verdade na verificação: suba um servidor próprio com `TT_GOOGLE_MOCK`, que liga o modo de teste do OmniAuth só em development. O botão "Entrar com Google" volta direto ao callback com uma conta de mentira daquele e-mail (`uid` derivado dele, `GoogleLogin.mock_auth`).

```sh
DEV_BROWSER_PORT=3100 TT_GOOGLE_MOCK=nova@example.com bin/dev-browser up
playwright-cli cookie-clear        # sai da conta de dev para entrar pelo Google
```

- A variável só entra quando é o script que sobe o servidor: com um servidor já na porta, o `up` só dá restart nele. Use outra porta ou derrube o servidor antes. Para trocar o e-mail, `down` e `up` de novo.
- E-mail sem conta leva a "Concluir cadastro"; e-mail de uma conta existente pede a senha dela para vincular. Para entrar direto, crie a `Identity` com o `uid` de `GoogleLogin.mock_auth(email).uid` por `bin/rails runner`.

Ver [login com Google](../funcionalidades/login-com-google.md).

# E-mail

Rode `mail espera`, `mail codigo` ou `mail link` logo depois da ação que envia. Eles esperam o `deliver_later` e avançam uma marca, então cada chamada devolve um e-mail novo, nunca o da anterior. Para reler o último, use `mail` ou `--ultimo`; `--timeout SEG` muda a espera de `mail codigo` e `mail link`. O fluxo típico da [verificação de e-mail](../funcionalidades/verificacao-de-email.md) é clicar em "reenviar" e ler o código com `mail codigo`.

# Bullet

Em development o Bullet só registra (em `log/bullet.log` e no log do Rails), sem footer nem alerta no HTML. `goto` e `shot` avisam quando surgem avisos novos, e o `down` mostra todos. Aviso do Bullet em código da tarefa deve ser corrigido antes de fechar. Em test o Bullet falha o teste (ver [testes](testes.md#bullet)).
