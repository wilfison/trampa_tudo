---
type: Convention
title: Componentes de UI (ui.*)
description: Regras, catálogo e passo a passo para criar os componentes Ruby chamados pelo helper ui nas views.
resource: ../app/components/ui/
tags: [frontend]
---

# Componentes de UI (`ui.*`)

O markup que se repete nas telas vem de componentes em Ruby puro, chamados pelo helper `ui` (`UiHelper`). Cada componente é uma classe em `app/components/ui/`, filha de `Ui::Base`, e monta o HTML com `tag.*`, `link_to` e `safe_join`, sem partial. O catálogo fica no `Ui::Builder` (`app/components/ui/builder.rb`): um método por componente, cada um com um exemplo de uso em comentário.

O sistema veio do labvida, adaptado para Bootstrap Icons, Turbo e Minitest.

```haml
= ui.page_header(title: "Vagas", icon: "briefcase") do |header|
  - header.actions do
    = ui.button "Nova vaga", url: new_job_path, variant: :primary, icon: "plus-lg"

= ui.card(title: "Detalhes da vaga", class: "mb-3") do |card|
  - card.actions do
    = ui.button "Editar", url: edit_job_path(@job), icon: "pencil", size: :sm
  %p= @job.description
  - card.footer do
    %small Publicada hoje
```

## Quando usar

- Toda view usa `ui.*` quando existe o componente.
- E-mail não usa `ui.*`: o HTML de e-mail não tem Bootstrap e precisa de estilo inline. Use os partials de `app/views/mailers/` ([e-mail](infraestrutura/e-mail.md#layout-e-componentes)). Não escreva `.card`, `btn btn-*`, `.dropdown-toggle` nem `.alert` à mão.

## Componentes

| Componente | Para quê |
|---|---|
| `ui.icon(nome, style: :outline)` | Ícone do [Bootstrap Icons](https://icons.getbootstrap.com) (`bi bi-<nome>`). `style: :fill` usa `bi-<nome>-fill`, que só existe para parte dos ícones |
| `ui.avatar(nome, size: :md, seed: nil)` | Círculo com as iniciais. `size:` aceita `xs`, `sm`, `md`, `lg` e `xl`. `seed:` (o id da pessoa) fixa uma das 12 cores do tema. Aceita e-mail no lugar do nome e, sem nome, mostra o ícone `person` |
| `ui.badge(texto, variant: :secondary, icon: nil)` | Pílula de status com fundo `*-subtle`. O `icon:` funciona como no `ui.button` |
| `ui.button(label, variant: :default, size:, icon:, url:, method:, confirm:, type: :button, turbo: true)` | Botão, ou link quando há `url:`. Detalhes abaixo da tabela |
| `ui.destroy_button(url, label: "Excluir", size:)` | Botão Excluir. Abre o modal que pede para digitar "excluir" (`Ui::DestroyModal`, controller `destroy-confirm`). O modal entra na página sob demanda, uma vez só |
| `ui.card(title:, body: true) { \|card\| }` | Card com `h2.card-title` e os slots `card.actions` (à direita do título) e `card.footer`. Com `body: false`, o bloco fica colado na borda |
| `ui.section(title:, badge:)` | Seção de formulário em card (`section.card.form-section`) |
| `ui.page_header(title:, icon:, badge:, subtitle:, tab_title:) { \|header\| }` | Cabeçalho da página, com o slot `header.actions`. Também define o `<title>` da aba (`content_for(:title)`): usa o `title`, ou o `tab_title` quando a aba precisa de outro texto |
| `ui.page_toolbar { \|toolbar\| }` | Barra entre o cabeçalho e o conteúdo. O slot `toolbar.start` fica à esquerda (filtro, busca) e o `toolbar.actions` à direita. Slot vazio não gera o lado dele; sem nenhum slot, a barra não sai |
| `ui.alert(mensagem, variant: :info, icon:, dismissible:)` | Alerta. `icon: true` usa o ícone da variante; um bloco substitui a mensagem |
| `ui.flash_messages(flash, inline: false)` | Mensagens do flash, já no layout. `notice` sai em verde e `alert` em vermelho; as outras chaves não aparecem. Flutuam no canto; com `inline: true` (ex.: login), ficam no fluxo da página |
| `ui.stat(label:, value:, icon:, url:, hint:)` | Número de resumo em bloco (home do admin): rótulo com ícone, valor com separador de milhar e uma linha de apoio opcional. Com `url:`, o bloco todo vira link |
| `ui.pagination(pagy)` | Navegação entre páginas (nav do Bootstrap do `pagy`), depois da lista. Com uma página só não desenha nada; os links mantêm os outros parâmetros da query. Os textos vêm do I18n do Rails (`pagy:` no `pt-BR.yml` sobrescreve o do gem) |
| `ui.dropdown(label:, icon:, variant:, size:, menu_end:, auto_close:, icon_only:, fixed:) { \|menu\| }` | Menu de ações, com os filhos `= menu.item(label, url)`, `= menu.header` e `= menu.divider`. Item sem url vira `<button>`. `icon_only: true` tira a seta e põe o label no `title`. `fixed: true` deixa o menu escapar de contêiner com overflow |

Mais sobre o `ui.button`:

- `icon:` aceita uma String (contorno) ou `{ name:, style: :fill }`.
- O bloco substitui o label.
- `variant: nil` deixa a cor por conta do `class:`.
- `method:` exige `url:` e gera um form nativo (`button_to`, num `d-inline-block`). O `form_class:` troca essa classe, por exemplo `d-block` junto com `w-100`.
- `confirm:` vira `data-turbo-confirm`, tanto no link quanto no botão do form.
- `turbo: false` põe `data-turbo="false"` no link ou, com `method:`, no form. Use quando a resposta redireciona para fora do app (`tel:`, outro domínio), que o Turbo não segue.

Todo componente aceita `**html_options`:

- o `class:` é somado às classes do componente (String ou Array, sem repetir);
- o `data:` é mesclado, e o do chamador vence.

Um valor inválido em `variant`, `size`, `style` ou `auto_close` levanta `ArgumentError` com a lista dos aceitos.

## Turbo

- Confirmação: `confirm:` gera `data-turbo-confirm`. Não use `data-confirm` nem `data-disable-with`, que são do rails-ujs, e o projeto não tem rails-ujs.
- Texto durante o envio: use `data: { turbo_submits_with: "Salvando..." }`.
- Ações com `method:` (`button_to`) e o modal de exclusão são enviados pelo Turbo via fetch. O controller precisa responder com `redirect_to ..., status: :see_other`; sem o 303, o Turbo repete o DELETE no destino.

## Slots e filhos

- **Slot** (`card.actions`, `card.footer`, `header.actions`, `toolbar.start`, `toolbar.actions`):
  - chame com `-` e um bloco, ou passe o conteúdo como argumento;
  - o slot devolve nil, então não aparece no corpo;
  - slot vazio não gera a tag.
- **Filho em linha** (`menu.item`, `menu.header`, `menu.divider`): chame com `=`. Sai no corpo, na ordem.
- O que sobra do bloco vira o corpo (`content` dentro do componente).

## Nome dos argumentos

- Controle acionável (botão, dropdown, item de menu): `label`.
- Contêiner (card, section, page_header): `title`.
- Notificação (alert): `message`.
- Os demais: `variant`, `size`, `icon`, `url`, `method`, `confirm`, `menu_end` e `auto_close`.

## Criar um componente novo

Crie quando o markup se repete em 3 ou mais lugares, ou quando o padrão visual pode mudar depois. Componentes do labvida que ainda podem vir: `table_card`, `table_actions`, `filter_dropdown` e `stat_card`.

1. **Teste primeiro**, em `test/components/ui/<nome>_test.rb`, numa classe filha de `ComponentTestCase` (`test/components/component_test_case.rb`).
   - Guarde o HTML com `render_ui ui.<nome>(...)` e confira com `assert_dom`.
   - Cubra o HTML padrão, cada opção, o escape do texto e o argumento inválido.
   - Para slot em HAML de verdade, use `render(inline: "...", type: :haml)`.
2. **Classe** `Ui::<Nome> < Ui::Base` em `app/components/ui/<nome>.rb`:
   - opções no `initialize`, validadas com `fetch_option`;
   - HTML em `#call`;
   - atributos com `html_attributes(classes, @html_options)`;
   - slots com `slot :nome`;
   - outros componentes por `ui.<outro>`.
3. **Método** no `Ui::Builder`, com uma linha de exemplo. Inclua o nome na lista do `test/helpers/ui_helper_test.rb`.
4. **Linha** na tabela acima.

## Proibido

- `html_safe` ou `raw` sobre texto que veio do chamador. Texto passado como argumento sai escapado pelo `tag.*`.
- CSS novo dentro do componente ou criado só por causa dele. Use as classes do Bootstrap 5.3 e de `app/assets/stylesheets/parts/*.scss`, com cores por variável do tema.
- `current_user`, `params` ou model dentro do componente. Ele recebe os dados prontos, e a view decide o que mostrar.
- Partial para componente.
- `ui.destroy_button` dentro de cache de fragmento: o `content_for` não é reaproveitado e o modal não viria. Layout novo que mostre esse botão precisa de `= yield :modals`.
- `ui.button` ou `menu.item` com `method:` dentro de outro form: form aninhado é HTML inválido, e o botão enviaria o form de fora. Use `form="id"` num `ui.button` sem `url:`, ou ponha a ação fora do form.
