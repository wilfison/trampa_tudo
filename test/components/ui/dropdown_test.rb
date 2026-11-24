require "test_helper"

class Ui::DropdownTest < ComponentTestCase
  def menu(**, &)
    render_ui ui.dropdown(label: "Mais", **, &)
  end

  test "gera o botão de toggle e a lista" do
    menu(icon: "three-dots") { "itens" }

    assert_dom 'div.btn-group > button.btn.btn-default.dropdown-toggle[type="button"]' \
               '[data-bs-toggle="dropdown"][aria-expanded="false"]', text: "Mais"
    assert_dom "button.dropdown-toggle > i.bi.bi-three-dots"
    assert_dom ".btn-group > button + ul.dropdown-menu", text: "itens"
    assert_dom "[data-bs-auto-close]", count: 0
  end

  test "imprime itens, cabeçalho e divisor na ordem" do
    menu do |m|
      safe_join([ m.header("Vaga"), m.item("PDF", "/j/1.pdf", icon: "file-pdf", target: "_blank"),
                  m.divider, m.item("Copiar link", "/j/1/link") ])
    end

    assert_dom "ul.dropdown-menu > li > h6.dropdown-header", text: "Vaga"
    assert_dom 'li > a.dropdown-item[href="/j/1.pdf"][target="_blank"] > i.bi-file-pdf'
    assert_dom "ul.dropdown-menu > li > hr.dropdown-divider"
    assert_equal [ "Vaga", "PDF", "", "Copiar link" ], css_select("ul.dropdown-menu > li").map { |li| li.text.strip }
  end

  test "item sem url vira button, para ação de modal ou Stimulus" do
    menu { |m| m.item("Candidatar", data: { bs_toggle: "modal" }) }

    assert_dom 'li > button.dropdown-item[type="button"][data-bs-toggle="modal"]', text: "Candidatar"
    assert_dom "a", count: 0
  end

  test "marca item ativo e desabilitado" do
    menu { |m| safe_join([ m.item("A", "/a", active: true), m.item("B", "/b", disabled: true) ]) }

    assert_dom 'a.dropdown-item.active[href="/a"][aria-current="true"]'
    assert_dom 'a.dropdown-item.disabled[href="/b"][aria-disabled="true"]'
  end

  test "liga method e confirm no item" do
    menu { |m| m.item("Duplicar", "/d", method: :post, confirm: "Certeza?") }

    assert_dom 'li > form.d-block[method="post"] > button.dropdown-item[data-turbo-confirm="Certeza?"]'
  end

  test "alinha o menu à direita" do
    menu(menu_end: true) { "" }

    assert_dom "ul.dropdown-menu.dropdown-menu-end"
  end

  test "repassa o auto_close" do
    menu(auto_close: :outside) { "" }
    assert_dom 'button[data-bs-auto-close="outside"]'

    menu(auto_close: false) { "" }
    assert_dom 'button[data-bs-auto-close="false"]'

    menu(auto_close: "inside") { "" }
    assert_dom 'button[data-bs-auto-close="inside"]'
  end

  test "aplica variante, tamanho e classe extra no grupo" do
    menu(variant: :primary, size: :sm, class: "ms-2") { "" }

    assert_dom "div.btn-group.ms-2 > button.btn.btn-primary.btn-sm.dropdown-toggle"
  end

  test "escapa label e itens" do
    html = ui.dropdown(label: "<b>x</b>") { |m| m.item("<i>y</i>", "/y") }

    assert_includes html, "&lt;b&gt;x&lt;/b&gt;"
    assert_includes html, "&lt;i&gt;y&lt;/i&gt;"
  end

  test "com icon_only mostra só o ícone, sem a seta, com o label no title" do
    menu(icon: "three-dots-vertical", icon_only: true, variant: nil) { "" }

    assert_dom 'button.btn[title="Mais"][aria-label="Mais"] > i.bi-three-dots-vertical'
    assert_dom ".dropdown-toggle", count: 0
    assert_equal "", css_select("button").first.text.strip
  end

  test "icon_only exige ícone" do
    assert_raises(ArgumentError, match: /icon_only precisa de icon/) { ui.dropdown(label: "X", icon_only: true) }
  end

  test "com fixed: true posiciona o menu fixo (escapa de overflow)" do
    menu(fixed: true) { "" }
    assert_dom %(button[data-bs-popper-config='{"strategy":"fixed"}'])

    menu { "" }
    assert_dom "[data-bs-popper-config]", count: 0
  end

  test "passa as classes do toggle" do
    menu(toggle_class: "btn-sm", variant: nil) { "" }

    assert_dom "button.btn.btn-sm.dropdown-toggle"
  end

  test "recusa auto_close desconhecido" do
    assert_raises(ArgumentError, match: /auto_close inválido/) { ui.dropdown(label: "X", auto_close: :sempre) { "" } }
  end
end
