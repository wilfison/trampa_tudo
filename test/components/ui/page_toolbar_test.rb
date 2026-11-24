require "test_helper"

class Ui::PageToolbarTest < ComponentTestCase
  test "põe o start à esquerda e as actions à direita" do
    render_ui(ui.page_toolbar do |t|
      t.start { "Filtro" }
      t.actions { ui.button("Nova", url: "/jobs/new") }
    end)

    assert_dom "div.page-toolbar > div:first-child", text: "Filtro"
    assert_dom "div.page-toolbar > div.ms-auto:last-child > a.btn", text: "Nova"
  end

  test "aceita o conteúdo do slot como argumento" do
    render_ui(ui.page_toolbar do |t|
      t.start("Busca")
      t.actions("Ação")
    end)

    assert_equal %w[Busca Ação], css_select(".page-toolbar > div").map(&:text)
  end

  test "sem actions gera só o lado esquerdo" do
    render_ui ui.page_toolbar { |t| t.start("Filtro") }

    assert_dom ".page-toolbar > div", count: 1, text: "Filtro"
    assert_dom ".ms-auto", count: 0
  end

  test "só com actions mantém o lado direito" do
    render_ui ui.page_toolbar { |t| t.actions("Nova") }

    assert_dom ".page-toolbar > div.ms-auto:only-child", text: "Nova"
  end

  test "sem nenhum slot não gera nada" do
    assert_equal "", ui.page_toolbar { |_t| "ignorado" }
  end

  test "escapa o texto dos slots" do
    assert_includes ui.page_toolbar { |t| t.start("<b>x</b>") }, "&lt;b&gt;x&lt;/b&gt;"
  end

  test "soma classes extras ao contêiner" do
    render_ui ui.page_toolbar(class: "mb-0") { |t| t.start("x") }

    assert_dom "div.page-toolbar.mb-0"
  end

  test "funciona com slots em HAML" do
    render_ui render(inline: <<~HAML, type: :haml)
      = ui.page_toolbar do |toolbar|
        - toolbar.start do
          %span Filtro
        - toolbar.actions do
          %a{ href: "/n" } Nova
    HAML

    assert_dom ".page-toolbar > div:first-child > span", text: "Filtro"
    assert_dom '.page-toolbar > div.ms-auto > a[href="/n"]', text: "Nova"
  end
end
