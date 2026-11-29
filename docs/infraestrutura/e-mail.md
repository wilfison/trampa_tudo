---
type: Configuration
title: Envio de e-mail
description: Mailers do app, layout e componentes dos e-mails (partials em app/views/mailer, estilo inline, logo anexado, modo escuro), previews obrigatórios, entrega com deliver_later pelo Solid Queue e captura no MailHog em development.
resource: ../../app/mailers/
tags: [e-mail, config]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T23:30:00Z
sources:
  - resource: ../../app/mailers/
  - resource: ../../app/views/layouts/mailer.html.haml
  - resource: ../../app/views/mailers/
  - resource: ../../app/helpers/mailer_helper.rb
  - resource: ../../config/environments/development.rb
  - resource: ../../test/mailers/previews/
  - resource: ../../app/mailers/job_posting_mailer.rb
  - resource: ../../app/mailers/job_application_mailer.rb
---

# Mailers

| Mailer | Assunto | Quando |
|---|---|---|
| `EmailVerificationMailer#code` | "Confirme seu e-mail no Trampa Tudo" | cadastro, reenvio e troca de e-mail ([verificação](../funcionalidades/verificacao-de-email.md)) |
| `EmailVerificationMailer#email_changed` | "O e-mail da sua conta no Trampa Tudo foi trocado" | troca de e-mail, para o endereço antigo |
| `PasswordsMailer#reset` | "Redefina sua senha no Trampa Tudo" | "esqueci a senha" ([autenticação](../funcionalidades/autenticacao.md)) |
| `JobPostingMailer#new_application` | "Nova candidatura na vaga \"…\"" | candidatura, para o dono ([notificações](../funcionalidades/notificacoes.md)) |
| `JobPostingMailer#deadline_approaching` | "Sua vaga \"…\" vence em breve" | job diário, até 3 dias antes do prazo |
| `JobPostingMailer#expired` | "Sua vaga \"…\" venceu" | job diário, depois do prazo |
| `JobPostingMailer#closed_by_admin` | "Sua vaga \"…\" foi encerrada pela moderação" | encerramento pelo admin |
| `JobApplicationMailer#job_posting_closed` | "A vaga \"…\" foi encerrada" | vaga encerrada pelo dono ou vencida, para cada candidato |

Todos são enviados com `deliver_later` e cada um tem versão HTML e texto, com o layout `mailer`. Os avisos de vaga e candidatura saem por `Notification::X.deliver_later`, e cada action confere de novo a regra da `Notification` do evento: se o aviso não vale mais, não manda nada (ver [notificações](../funcionalidades/notificacoes.md#camada-de-notificação)).

As views de todos os mailers ficam juntas em `app/views/mailers/<mailer>/` (por exemplo, `app/views/mailers/passwords_mailer/reset.html.haml`), ao lado dos componentes. O `ApplicationMailer` aponta para lá com `default template_path:`. O `bin/rails g mailer` ainda cria as views em `app/views/<mailer>/`: mova-as para `app/views/mailers/`. O `test/mailers/previews_test.rb` falha se sobrar alguma pasta `app/views/*_mailer`.

# Layout e componentes

O layout `layouts/mailer.html.haml` monta a página: fundo cinza-claro, coluna de 600 px com o logo, cartão branco com o `yield` e rodapé ("Trampa Tudo · vagas e carreiras" e o link para o site). O `layouts/mailer.text.erb` põe o mesmo rodapé, em texto, depois do `yield`.

A versão texto de cada e-mail (`<action>.text.erb`) é ERB, não HAML: o Rails não escapa o ERB de `text/plain`, e o HAML escaparia o conteúdo do usuário (um título com `&` ou aspas sairia como `&amp;` e `&quot;`).

- **Estilo inline, sem gem.** Cliente de e-mail ignora boa parte do `<style>`, então todo estilo vai em `style=`. Os estilos ficam no `MailerHelper` (hash `MAIL_STYLES`), aplicados com `%td{ **mail_attrs(:nome) }`, que põe o `style` e a classe `mail-<nome>`. Só o layout e os partials da raiz de `app/views/mailers/` os usam. A view de cada e-mail não leva estilo. O `<style>` do layout só ajusta o celular (abaixo de 620 px) e o [modo escuro](#modo-escuro). O `InlineStyles` do haml-lint fica desligado só nesses arquivos (`.haml-lint.yml`).
- **Tabela no lugar de `div`** para estrutura e botão (`mail_table`), porque o Outlook só respeita largura e espaçamento em tabela.
- **Logo** em PNG (`trampatudo-horizontal-email.png` e, para o modo escuro, `trampatudo-horizontal-negativo-email.png`, gerados pelo [bin/marca](../desenvolvimento/marca.md)), anexados inline (`cid:`, `logo.png` e `logo-escuro.png`) pelo `ApplicationMailer` em todo e-mail e mostrados com `mail_logo`. O tamanho de exibição (`LOGO_SIZE`) é a metade do PNG, lida do cabeçalho do arquivo. Não usa URL porque muitos clientes não mostram SVG e o Outlook bloqueia imagem externa ([guia da marca](../guia-da-marca.md)).
- **Preheader:** `content_for :preheader, "..."` na view define o texto que a caixa de entrada mostra ao lado do assunto (fica oculto no corpo).
- Cores do [guia da marca](../guia-da-marca.md): títulos e botão no azul `#1A2F66`, texto `#1E293B`. O rosa não aparece, porque não tem contraste em texto pequeno.

| Partial | Uso |
|---|---|
| `render "mailers/heading", text:` | título do e-mail |
| `render layout: "mailers/paragraph", locals: { muted: false } do` | parágrafo. `muted: true` deixa cinza e menor, para o "se não foi você, ignore" |
| `render "mailers/button", label:, url:` | botão (link dentro de célula com fundo) e, embaixo, a URL para copiar |
| `render "mailers/code", code:` | código de 6 dígitos em destaque |
| `render layout: "mailers/notice", locals: { tone: :info } do` | caixa com borda à esquerda. `tone: :warning` é para aviso de segurança |
| `render "mailers/divider"` | separador |
| `mail_link label, url` | link no meio do texto. É helper do `MailerHelper`, e não partial: o partial deixa uma quebra de linha que vira espaço antes da pontuação seguinte |

E-mail novo: monte a view só com esses partials. Precisou de outro visual, crie um partial em `app/views/mailers/` com o estilo em `MAIL_STYLES` e, se tiver cor, o par escuro em `MAIL_DARK_STYLES`. Os componentes `ui.*` ([componentes de UI](../componentes-ui.md)) são do app, que tem Bootstrap, e não servem para e-mail.

# Modo escuro

Cada cliente de e-mail trata o modo escuro de um jeito, e o e-mail se defende de três:

| Cliente | O que faz | Como o e-mail responde |
|---|---|---|
| Apple Mail, Mail do iOS | lê `prefers-color-scheme` | `@media (prefers-color-scheme: dark)` troca as cores pelas do modo escuro do app e o logo pelo negativo |
| Outlook.com | escurece sozinho e marca os elementos com `data-ogsc` | as mesmas regras, com o prefixo `[data-ogsc]` (não verificado num Outlook.com de verdade) |
| Gmail, Outlook do Windows | escurecem o fundo e o texto por conta própria, sem ler o `<style>` e sem mexer nas imagens | o logo claro vem sobre uma placa da cor do fundo claro, que some no modo claro e o mantém legível no fundo escuro; se o Gmail inverter a imagem (faz isso com imagem pequena), a placa escurece e o logo clareia |

- Cada estilo com cor tem o par escuro em `MAIL_DARK_STYLES` (as cores de `parts/_theme`: página `#121212`, cartão `#1C1C1C`, texto `#E5E5E5`; o botão inverte, claro com texto azul). O `mail_dark_css` gera as regras com `!important`, que vencem o `style=` inline.
- O `<head>` declara `color-scheme` e `supported-color-schemes` como `light dark`, o que diz ao cliente que o e-mail já tem as duas versões.
- O logo escuro fica num `div` com `display: none` e `mso-hide: all`: quem não lê o `<style>` nunca o mostra.
- Para ver: no navegador, emule o esquema escuro (`page.emulateMedia({ colorScheme: 'dark' })` no `playwright-cli run-code`) e abra o preview com `?part=text%2Fhtml`.

# Previews

Todo mailer tem preview em `test/mailers/previews/`, visível em http://localhost:3000/rails/mailers com o `bin/dev` no ar. O preview monta o usuário em memória (`User.new` e `define_singleton_method` para o código ou o token), sem ler nem gravar no banco de dev.

`test/mailers/previews_test.rb` cobra a regra: falha se uma action pública de um `ApplicationMailer` não tiver método no `*Preview` correspondente, e renderiza todo preview conferindo o logo e o rodapé no HTML e no texto. `test/helpers/mailer_helper_test.rb` confere que todo estilo escuro tem o par claro.

# Entrega por ambiente

| Ambiente | Entrega | Jobs |
|---|---|---|
| development | SMTP para o MailHog (container Docker, SMTP em `localhost:1025`, interface em http://localhost:8025), que captura sem entregar; `TT_SMTP_ADDRESS`/`TT_SMTP_PORT` trocam o endereço | Solid Queue no processo `jobs` do `bin/dev`, ou dentro do Puma quando o `bin/dev-browser` sobe o próprio servidor |
| test | `:test` (`ActionMailer::Base.deliveries`) | |
| production | ainda sem SMTP configurado (o bloco `smtp_settings` está comentado); exige `TT_APP_HOST` e `TT_MAILER_FROM` | Solid Queue no Puma |

Com o `bin/dev` no ar, o processo `jobs` do foreman não recarrega código: mudou config ou mailer, reinicie o `bin/dev` antes de conferir e-mail.

# Conferir e-mail em development

O [dev-browser](../desenvolvimento/dev-browser.md) lê o MailHog: `bin/dev-browser mail`, `mail espera`, `mail codigo` e `mail link`.
