require "test_helper"

class Ui::AlertTest < ComponentTestCase
  test "gera o alerta info por padrão" do
    assert_equal '<div class="alert alert-info" role="alert">Atenção</div>', ui.alert("Atenção")
  end

  test "aplica a variante" do
    render_ui ui.alert("X", variant: :warning)

    assert_dom 'div.alert.alert-warning[role="alert"]'
  end

  test "com icon: true usa o ícone da variante" do
    { info: "info-circle", success: "check-circle", warning: "exclamation-triangle", danger: "x-circle" }
      .each do |variant, icon|
        render_ui ui.alert("X", variant: variant, icon: true)

        assert_dom ".alert > i.bi.bi-#{icon}"
      end
  end

  test "aceita um ícone próprio" do
    render_ui ui.alert("X", icon: "megaphone")

    assert_dom ".alert > i.bi-megaphone"
  end

  test "dismissible soma as classes e o botão de fechar" do
    render_ui ui.alert("X", dismissible: true)

    assert_dom "div.alert.alert-info.alert-dismissible.fade.show"
    assert_dom '.alert > button.btn-close[type="button"][data-bs-dismiss="alert"][aria-label="Fechar"]'
  end

  test "usa o bloco no lugar da mensagem" do
    render_ui ui.alert(variant: :success) { tag.div("Salvo", class: "msg") }

    assert_dom ".alert-success > div.msg", text: "Salvo"
  end

  test "soma classes extras" do
    render_ui ui.alert("X", class: [ "d-flex", nil, "notification" ])

    assert_dom "div.alert.alert-info.d-flex.notification"
  end

  test "escapa a mensagem" do
    assert_includes ui.alert("<b>x</b>"), "&lt;b&gt;x&lt;/b&gt;"
  end

  test "recusa variante desconhecida" do
    assert_raises(ArgumentError, match: /variant inválido/) { ui.alert("X", variant: :roxo) }
  end
end
