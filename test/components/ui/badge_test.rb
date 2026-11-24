require "test_helper"

class Ui::BadgeTest < ComponentTestCase
  test "desenha a pílula com o fundo suave e o texto forte da variante" do
    assert_equal '<span class="badge rounded-pill bg-success-subtle text-success-emphasis ' \
                 'border border-success-subtle">Aberta</span>', ui.badge("Aberta", variant: :success)
  end

  test "usa secondary por padrão" do
    render_ui ui.badge("X")

    assert_dom "span.badge.bg-secondary-subtle.text-secondary-emphasis"
  end

  test "soma classes e atributos extras" do
    render_ui ui.badge("X", variant: "danger", class: "w-100", title: "Encerrada")

    assert_dom 'span.badge.bg-danger-subtle.w-100[title="Encerrada"]', text: "X"
  end

  test "escapa o texto" do
    assert_includes ui.badge("<b>x</b>"), "&lt;b&gt;x&lt;/b&gt;"
  end

  test "mostra o ícone antes do texto, escapando o texto" do
    html = render_ui ui.badge("<b>x</b>", icon: "lock")

    assert_dom "span.badge i.bi.bi-lock"
    assert_includes html, "</i> &lt;b&gt;x&lt;/b&gt;"
  end

  test "recusa variante desconhecida" do
    assert_raises(ArgumentError, match: /variant inválido: :roxo/) { ui.badge("X", variant: :roxo) }
  end
end
