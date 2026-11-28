require "test_helper"

class Ui::StatTest < ComponentTestCase
  test "mostra rótulo, valor com separador de milhar e apoio" do
    render_ui ui.stat(label: "Vagas", value: 1234, icon: "briefcase", hint: "3 nesta semana")

    assert_dom "div.stat .stat-label i.bi.bi-briefcase"
    assert_dom "div.stat .stat-label", text: "Vagas"
    assert_dom "div.stat .stat-value", text: "1.234"
    assert_dom "div.stat .stat-hint", text: "3 nesta semana"
  end

  test "com url, o bloco todo é link" do
    render_ui ui.stat(label: "Vagas", value: 2, url: "/admin/vagas", class: "h-100")

    assert_dom "a.stat.stat-link.h-100[href='/admin/vagas'] .stat-value", text: "2"
  end

  test "sem apoio, não desenha a linha" do
    render_ui ui.stat(label: "Vagas", value: 0)

    assert_dom ".stat-hint", count: 0
  end

  test "escapa o rótulo" do
    assert_includes ui.stat(label: "<b>x</b>", value: 1), "&lt;b&gt;x&lt;/b&gt;"
  end
end
