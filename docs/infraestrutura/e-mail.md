---
type: Configuration
title: Envio de e-mail
description: Mailers do app, layout e componentes dos e-mails (partials em app/views/mailer, estilo inline, logo anexado), previews obrigatórios, entrega com deliver_later pelo Solid Queue e captura no MailHog em development.
resource: ../../app/mailers/
tags: [e-mail, config]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T19:00:00Z
sources:
  - resource: ../../app/mailers/
  - resource: ../../app/views/layouts/mailer.html.haml
  - resource: ../../app/views/mailer/
  - resource: ../../app/helpers/mailer_helper.rb
  - resource: ../../config/environments/development.rb
  - resource: ../../test/mailers/previews/
---

# Mailers

| Mailer | Assunto | Quando |
|---|---|---|
| `EmailVerificationMailer#code` | "Confirme seu e-mail no Trampa Tudo" | cadastro, reenvio e troca de e-mail ([verificação](../funcionalidades/verificacao-de-email.md)) |
| `EmailVerificationMailer#email_changed` | "O e-mail da sua conta no Trampa Tudo foi trocado" | troca de e-mail, para o endereço antigo |
| `PasswordsMailer#reset` | "Redefina sua senha no Trampa Tudo" | "esqueci a senha" ([autenticação](../funcionalidades/autenticacao.md)) |

Todos são enviados com `deliver_later` e cada um tem versão HTML e texto (`app/views/*_mailer/`, layout `mailer`).

# Layout e componentes

O layout `layouts/mailer.html.haml` monta a página: fundo cinza-claro, coluna de 600 px com o logo, cartão branco com o `yield` e rodapé ("Trampa Tudo · vagas e carreiras" e o link para o site). O `layouts/mailer.text.haml` põe o mesmo rodapé, em texto, depois do `yield`.

- **Estilo inline, sem gem.** Cliente de e-mail ignora boa parte do `<style>`, então todo estilo vai em `style=`. Os estilos ficam no `MailerHelper` (`mail_style(:nome)`, hash `MAIL_STYLES`), e só o layout e os partials de `app/views/mailer/` os usam. A view de cada e-mail não leva estilo. O `<style>` do layout só ajusta o celular (abaixo de 620 px). O `InlineStyles` do haml-lint fica desligado só nesses arquivos (`.haml-lint.yml`).
- **Tabela no lugar de `div`** para estrutura e botão (`mail_table`), porque o Outlook só respeita largura e espaçamento em tabela.
- **Logo** em PNG (`trampatudo-horizontal-email.png`, gerado pelo [bin/marca](../desenvolvimento/marca.md)), anexado inline (`cid:`) pelo `ApplicationMailer` em todo e-mail. Não usa URL porque muitos clientes não mostram SVG e o Outlook bloqueia imagem externa ([guia da marca](../guia-da-marca.md)).
- **Preheader:** `content_for :preheader, "..."` na view define o texto que a caixa de entrada mostra ao lado do assunto (fica oculto no corpo).
- Cores do [guia da marca](../guia-da-marca.md): títulos e botão no azul `#1A2F66`, texto `#1E293B`. O rosa não aparece, porque não tem contraste em texto pequeno.

| Partial | Uso |
|---|---|
| `render "mailer/heading", text:` | título do e-mail |
| `render layout: "mailer/paragraph", locals: { muted: false } do` | parágrafo. `muted: true` deixa cinza e menor, para o "se não foi você, ignore" |
| `render "mailer/button", label:, url:` | botão (link dentro de célula com fundo) e, embaixo, a URL para copiar |
| `render "mailer/code", code:` | código de 6 dígitos em destaque |
| `render layout: "mailer/notice", locals: { tone: :info } do` | caixa com borda à esquerda. `tone: :warning` é para aviso de segurança |
| `render "mailer/divider"` | separador |

E-mail novo: monte a view só com esses partials. Precisou de outro visual, crie um partial em `app/views/mailer/` com o estilo em `MAIL_STYLES`. Os componentes `ui.*` ([componentes de UI](../componentes-ui.md)) são do app, que tem Bootstrap, e não servem para e-mail.

# Previews

Todo mailer tem preview em `test/mailers/previews/`, visível em http://localhost:3000/rails/mailers com o `bin/dev` no ar. O preview monta o usuário em memória (`User.new` e `define_singleton_method` para o código ou o token), sem ler nem gravar no banco de dev.

`test/mailers/previews_test.rb` cobra a regra: falha se uma action pública de um `ApplicationMailer` não tiver método no `*Preview` correspondente, e renderiza todo preview conferindo o logo e o rodapé no HTML e no texto.

# Entrega por ambiente

| Ambiente | Entrega | Jobs |
|---|---|---|
| development | SMTP para o MailHog (container Docker, SMTP em `localhost:1025`, interface em http://localhost:8025), que captura sem entregar; `TT_SMTP_ADDRESS`/`TT_SMTP_PORT` trocam o endereço | Solid Queue no processo `jobs` do `bin/dev`, ou dentro do Puma quando o `bin/dev-browser` sobe o próprio servidor |
| test | `:test` (`ActionMailer::Base.deliveries`) | |
| production | ainda sem SMTP configurado (o bloco `smtp_settings` está comentado); exige `TT_APP_HOST` e `TT_MAILER_FROM` | Solid Queue no Puma |

Com o `bin/dev` no ar, o processo `jobs` do foreman não recarrega código: mudou config ou mailer, reinicie o `bin/dev` antes de conferir e-mail.

# Conferir e-mail em development

O [dev-browser](../desenvolvimento/dev-browser.md) lê o MailHog: `bin/dev-browser mail`, `mail espera`, `mail codigo` e `mail link`.
