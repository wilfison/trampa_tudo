require "test_helper"

class Ui::CardTest < ComponentTestCase
  test "sem título nem ações tem só o corpo" do
    assert_equal '<div class="card"><div class="card-body">corpo</div></div>', ui.card { "corpo" }
  end

  test "com título gera o cabeçalho com h2" do
    render_ui ui.card(title: "Informações", class: "mb-3") { "corpo" }

    assert_dom "div.card.mb-3 > .card-header.card-header-flex > h2.card-title", text: "Informações"
    assert_dom "div.card > .card-body", text: "corpo"
  end

  test "põe as ações à direita do título" do
    render_ui(ui.card(title: "Vaga") do |card|
      card.actions { link_to("Editar", "/x") }
      "corpo"
    end)

    assert_dom ".card-header > h2.card-title + div.d-flex.ms-auto > a", text: "Editar"
    assert_dom ".card-body a", count: 0
  end

  test "agrupa várias ações num bloco só, à direita" do
    render_ui ui.card(title: "Vaga") { |card| card.actions { ui.button("A") + ui.button("B") } }

    assert_dom ".card-header > *", count: 2
    assert_dom ".card-header > div.ms-auto > button", count: 2
  end

  test "gera cabeçalho só com ações, sem título" do
    render_ui ui.card { |c| c.actions("Ação") }

    assert_dom ".card-header > div.ms-auto:only-child", text: "Ação"
    assert_dom ".card-title", count: 0
  end

  test "gera o rodapé só quando o slot é preenchido" do
    render_ui ui.card { "x" }
    assert_dom ".card-footer", count: 0

    render_ui ui.card { |c| c.footer("Total") }
    assert_dom ".card > .card-footer", text: "Total"
  end

  test "com body: false põe o bloco direto no card" do
    assert_equal '<div class="card"><ul class="list-group"></ul></div>',
                 ui.card(body: false) { tag.ul(class: "list-group") }
  end

  test "escapa o título" do
    assert_includes ui.card(title: "<b>x</b>") { "c" }, "&lt;b&gt;x&lt;/b&gt;"
  end

  test "num template HAML, o slot não se repete no corpo" do
    render_ui render(inline: <<~HAML, type: :haml)
      = ui.card(title: "T") do |card|
        - card.actions do
          %a.btn Editar
        %p corpo
        - card.footer do
          %small rodapé
    HAML

    assert_dom "a.btn", count: 1
    assert_dom ".card-header a.btn"
    assert_dom "small", count: 1
    assert_dom ".card-footer small"
    assert_dom ".card-body p", text: "corpo"
  end
end
