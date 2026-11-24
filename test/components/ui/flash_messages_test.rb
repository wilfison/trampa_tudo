require "test_helper"

class Ui::FlashMessagesTest < ComponentTestCase
  test "notice vira alerta de sucesso flutuante, com botão de fechar" do
    render_ui ui.flash_messages({ "notice" => "Salvo" })

    assert_dom ".alert.alert-success.alert-dismissible.d-flex.notification[role=alert] > div", text: "Salvo"
    assert_dom ".alert button.btn-close"
  end

  test "alert vira alerta de perigo" do
    render_ui ui.flash_messages({ "alert" => "Negado" })

    assert_dom ".alert.alert-danger.notification", text: "Negado"
  end

  test "mostra notice e alert juntos, na ordem do flash" do
    render_ui ui.flash_messages({ "alert" => "Negado", "notice" => "Salvo" })

    assert_equal %w[Negado Salvo], css_select(".alert").map(&:text)
  end

  test "inline fica no fluxo da página" do
    render_ui ui.flash_messages({ "notice" => "Salvo" }, inline: true)

    assert_dom ".alert.d-flex"
    assert_dom ".notification", count: 0
  end

  test "ignora as outras chaves do flash" do
    assert_predicate ui.flash_messages({ "timedout" => true, "info" => "x" }), :blank?
  end

  test "sem flash não gera nada" do
    assert_predicate ui.flash_messages({}), :blank?
  end

  test "quebra as linhas da mensagem" do
    render_ui ui.flash_messages({ "notice" => "um\ndois" })

    assert_dom ".alert > div > br"
  end

  test "aceita o flash real da requisição" do
    flash[:notice] = "Salvo"
    render_ui ui.flash_messages(flash)

    assert_dom ".alert.alert-success", text: "Salvo"
  end

  test "remove HTML perigoso da mensagem" do
    assert_not_includes ui.flash_messages({ "alert" => "<script>alert(1)</script>oi" }), "<script"
  end
end
