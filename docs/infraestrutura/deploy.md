---
type: Configuration
title: Deploy (Kamal)
description: Configuração de deploy com Kamal que veio do Rails 8; ainda com valores de exemplo e sem produção no ar.
resource: ../../config/deploy.yml
tags: [config]
status: draft
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-28T18:00:00Z
sources:
  - resource: ../../config/deploy.yml
  - resource: ../../Dockerfile
---

# Situação

Não há produção no ar: o projeto é uma prova de conceito e o deploy fica para o fim (ver [plano](../plano.md)). O que existe é a configuração gerada pelo Rails 8:

- `config/deploy.yml`: serviço `trampa_tudo`, servidor e registry de exemplo (`192.168.0.1`, `localhost:5555`), `RAILS_MASTER_KEY` como segredo, `SOLID_QUEUE_IN_PUMA: true`, volume `trampa_tudo_storage` e aliases `console`, `shell`, `logs` e `dbc`.
- `Dockerfile` e `bin/docker-entrypoint`, com Thruster na frente do Puma.
- `.kamal/secrets` e hooks de exemplo em `.kamal/hooks/`.

# O que production já exige

- `TT_APP_HOST` e `TT_MAILER_FROM` (ou as credentials equivalentes) no boot, e as variáveis do banco (ver [configuração](configuracao.md)).
- Os quatro bancos de production (ver [banco de dados](banco-de-dados.md)).
- Um SMTP: o bloco `smtp_settings` de `production.rb` ainda está comentado (ver [e-mail](e-mail.md)).
- Login com Google (opcional): sem as credenciais o botão some; ver abaixo.
- HTTPS na frente do app: `production.rb` liga `assume_ssl` e `force_ssl` (HSTS e cookie `Secure`). Com `assume_ssl`, o app trata todo pedido como HTTPS e não redireciona: o redirect de HTTP para HTTPS é do proxy. O bloco `proxy` com `ssl: true` do `config/deploy.yml` ainda está comentado; sem um proxy que termine o TLS, o app responde por HTTP puro, mas o navegador descarta os cookies `Secure` e ninguém consegue entrar.

# Login com Google

O [login com Google](../funcionalidades/login-com-google.md) fica desligado até haver as credenciais. Para ligar (conferido na documentação do Google em 28/11/2026):

- Um projeto no Google Cloud só para production (o Google pede projetos separados para teste e produção), com a tela de consentimento publicada ("In production") e um client OAuth "Aplicativo da Web" com a URI de redirecionamento `https://DOMINIO/auth/google_oauth2/callback`.
- `TT_GOOGLE_CLIENT_ID` e `TT_GOOGLE_CLIENT_SECRET` (ou `credentials.google`), ver [configuração](configuracao.md). O host do retorno vem de `TT_APP_HOST`.
- Para o nome e o logo aparecerem na tela de consentimento, a verificação de marca do Google, que confere o domínio da página inicial, de `/termos`, de `/privacidade` e da URI de retorno. Os escopos `email` e `profile` não são sensíveis: não há a revisão pesada de escopos.
- Depois que houver contas criadas pelo Google, não desligue o login com Google (remover ou trocar errado as credenciais): essas contas não têm senha e só voltam a entrar pelo "Esqueci minha senha".
- Para testar em development com o Google de verdade: outro projeto, em modo "Testing", com a própria conta como usuário de teste e a URI `http://localhost:3000/auth/google_oauth2/callback`.
