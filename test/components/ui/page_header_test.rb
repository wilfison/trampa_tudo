require "test_helper"

class Ui::PageHeaderTest < ComponentTestCase
  test "só com título" do
    assert_equal '<header class="page-header"><div><h1 class="page-title"><span>Vagas</span></h1></div></header>',
                 ui.page_header(title: "Vagas")
  end

  test "com ícone e badge no h1" do
    render_ui ui.page_header(title: "Vaga 1", icon: "briefcase", badge: ui.badge("Aberta"))

    assert_dom "h1.page-title > i.bi.bi-briefcase + span + span.badge", text: "Aberta"
  end

  test "com subtítulo" do
    render_ui ui.page_header(title: "Início", subtitle: "Hoje")

    assert_dom "header.page-header > div > h1.page-title + p.page-subtitle", text: "Hoje"
  end

  test "com ações pelo slot" do
    render_ui ui.page_header(title: "Vagas") { |h| h.actions { ui.button("Nova", url: "/jobs/new") } }

    assert_dom "header.page-header > .page-actions > a.btn", text: "Nova"
  end

  test "sem ações não gera a área" do
    render_ui ui.page_header(title: "X")

    assert_dom ".page-actions", count: 0
  end

  test "escapa título e subtítulo" do
    html = ui.page_header(title: "<b>t</b>", subtitle: "<i>s</i>")

    assert_includes html, "&lt;b&gt;t&lt;/b&gt;"
    assert_includes html, "&lt;i&gt;s&lt;/i&gt;"
  end

  test "o título da aba é o título da página" do
    ui.page_header(title: "Vagas")

    assert_equal "Vagas", content_for(:title)
  end

  test "o título da aba aceita um texto próprio" do
    ui.page_header(title: "Vaga 1", tab_title: "Editar vaga")

    assert_equal "Editar vaga", content_for(:title)
  end

  test "o título da aba sai escapado" do
    ui.page_header(title: "</title><b>x</b>")

    assert_equal "&lt;/title&gt;&lt;b&gt;x&lt;/b&gt;", content_for(:title)
  end
end
