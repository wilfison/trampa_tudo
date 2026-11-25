require "test_helper"

class Ui::ButtonTest < ComponentTestCase
  test "gera um botão neutro do tipo button por padrão" do
    assert_equal '<button class="btn btn-default" type="button">Voltar</button>', ui.button("Voltar")
  end

  test "gera submit com type: :submit" do
    render_ui ui.button("Salvar", variant: :success, type: :submit)

    assert_dom 'button.btn.btn-success[type="submit"]'
  end

  test "gera link com url" do
    render_ui ui.button("Editar", url: "/jobs/1/edit", variant: :primary)

    assert_dom 'a.btn.btn-primary[href="/jobs/1/edit"]', text: "Editar"
    assert_dom "[type]", count: 0
  end

  test "traduz as variantes outline" do
    render_ui ui.button("Excluir", variant: :outline_danger)

    assert_dom "button.btn.btn-outline-danger"
  end

  test "com variant: nil não põe cor nem repete o btn do chamador" do
    assert_includes ui.button("X", variant: nil, class: "btn btn-danger"), 'class="btn btn-danger"'
  end

  test "soma o tamanho" do
    render_ui ui.button("X", size: :sm) + ui.button("Y", size: "lg")

    assert_dom "button.btn.btn-default.btn-sm", text: "X"
    assert_dom "button.btn-lg", text: "Y"
  end

  test "põe o ícone antes do texto, separado por um espaço" do
    assert_includes ui.button("Editar", icon: "pencil"), '<i class="bi bi-pencil" aria-hidden="true"></i> Editar'
  end

  test "aceita ícone preenchido por hash" do
    render_ui ui.button("Favoritar", icon: { name: "star", style: :fill })

    assert_dom "button i.bi.bi-star-fill"
  end

  test "confirm em link usa o data-turbo-confirm" do
    render_ui ui.button("Sair", url: "/sair", confirm: "Deseja sair?")

    assert_dom 'a[href="/sair"][data-turbo-confirm="Deseja sair?"]'
  end

  test "com method gera um form nativo com o confirm no botão" do
    render_ui ui.button("Duplicar", url: "/j/1/duplicate", method: :post, confirm: "Deseja duplicar?",
                                    variant: :primary)

    assert_dom 'form.d-inline-block[action="/j/1/duplicate"][method="post"] > ' \
               'button.btn.btn-primary[type="submit"][data-turbo-confirm="Deseja duplicar?"]', text: "Duplicar"
  end

  test "com method não gera link nem data-method" do
    render_ui ui.button("Duplicar", url: "/d", method: :post)

    assert_dom "a", count: 0
    assert_dom "[data-method]", count: 0
  end

  test "com method manda o método real no campo _method" do
    render_ui ui.button("Apagar", url: "/d", method: :delete)

    assert_dom 'form[method="post"] input[name="_method"][value="delete"]'
  end

  test "com method soma classes e data no botão" do
    render_ui ui.button("X", url: "/d", method: :post, class: "loading", data: { controller: "y" })

    assert_dom 'button.btn.loading[data-controller="y"]'
  end

  test "com method aceita a classe do form" do
    render_ui ui.button("X", url: "/d", method: :post, form_class: "d-block")

    assert_dom "form.d-block > button"
  end

  test "turbo: false põe o data-turbo no form, e não no botão" do
    render_ui ui.button("Ligar", url: "/c", method: :post, turbo: false)

    assert_dom 'form[data-turbo="false"] > button:not([data-turbo])'
  end

  test "turbo: false em link põe o data-turbo no link" do
    render_ui ui.button("Sair", url: "/sair", turbo: false)

    assert_dom 'a[href="/sair"][data-turbo="false"]'
  end

  test "recusa method sem url" do
    assert_raises(ArgumentError, match: /method só funciona com url/) { ui.button("Excluir", method: :delete) }
  end

  test "repassa class, data, target, rel, title e disabled" do
    render_ui ui.button("PDF", url: "/x.pdf", class: "loading", data: { controller: "y" }, target: "_blank",
                               rel: "noopener", title: "Baixar") + ui.button("X", disabled: true)

    assert_dom 'a.btn.btn-default.loading[data-controller="y"][target="_blank"][rel="noopener"][title="Baixar"]'
    assert_dom "button[disabled]"
  end

  test "usa o bloco no lugar do label" do
    render_ui ui.button(icon: "check") { tag.span("Aprovar") }

    assert_dom "button i.bi-check + span", text: "Aprovar"
  end

  test "escapa o label" do
    assert_includes ui.button("<b>x</b>"), "&lt;b&gt;x&lt;/b&gt;"
  end

  test "recusa variante e tamanho desconhecidos" do
    assert_raises(ArgumentError, match: /variant inválido/) { ui.button("X", variant: :roxo) }
    assert_raises(ArgumentError, match: /size inválido/) { ui.button("X", size: :xl) }
  end
end
