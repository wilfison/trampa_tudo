require "test_helper"

class Ui::DestroyButtonTest < ComponentTestCase
  test "abre o modal de exclusão com o caminho do DELETE" do
    render_ui ui.destroy_button("/jobs/1")

    assert_dom 'button.btn.btn-outline-danger[type="button"][data-bs-toggle="modal"]' \
               '[data-bs-target="#modal-destroy-confirm"][data-form-action="/jobs/1"]', text: "Excluir"
  end

  test "mostra o ícone da lixeira" do
    render_ui ui.destroy_button("/x")

    assert_dom "button i.bi.bi-trash"
  end

  test "aceita tamanho, classe e rótulo" do
    render_ui ui.destroy_button("/x", size: :sm, class: "ms-3", label: "Remover")

    assert_dom "button.btn-sm.ms-3", text: "Remover"
  end

  test "soma data attributes sem perder os do modal" do
    render_ui ui.destroy_button("/x", data: { controller: "y" })

    assert_dom 'button[data-controller="y"][data-bs-toggle="modal"]'
  end

  test "registra o modal uma vez só por página" do
    2.times { ui.destroy_button("/x") }
    render_ui content_for(:modals)

    assert_dom "#modal-destroy-confirm", count: 1
  end

  test "escapa o rótulo" do
    assert_includes ui.destroy_button("/x", label: "<b>x</b>"), "&lt;b&gt;x&lt;/b&gt;"
  end
end
