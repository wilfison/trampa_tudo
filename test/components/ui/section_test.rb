require "test_helper"

class Ui::SectionTest < ComponentTestCase
  test "gera a seção em card com o título" do
    assert_equal '<section class="card form-section"><div class="card-header card-header-flex">' \
                 '<h2 class="card-title">Contato</h2></div><div class="card-body">corpo</div></section>',
                 ui.section(title: "Contato") { "corpo" }
  end

  test "põe o badge ao lado do título" do
    render_ui ui.section(title: "Vaga", badge: ui.badge("Rascunho")) { "corpo" }

    assert_dom "section.card.form-section .card-header > div > h2.card-title + span.badge", text: "Rascunho"
  end

  test "soma classes extras" do
    render_ui ui.section(title: "X", class: "mt-0") { "c" }

    assert_dom "section.card.form-section.mt-0"
  end

  test "exige o título" do
    assert_raises(ArgumentError, match: /title/) { ui.section { "c" } }
  end
end
