require "test_helper"

class Ui::DestroyModalTest < ComponentTestCase
  setup { render_ui Ui::DestroyModal.new(self).render }

  test "liga o modal ao controller destroy-confirm" do
    assert_dom '.modal.fade#modal-destroy-confirm[data-controller="destroy-confirm"]'
    assert_dom '[data-action*="show.bs.modal->destroy-confirm#prepare"]'
  end

  test "tem o form de DELETE com os alvos do controller" do
    assert_dom 'form[data-destroy-confirm-target="form"] input[name="_method"][value="delete"]'
    assert_dom 'input#confirm_destroy_input[data-destroy-confirm-target="input"]' \
               '[data-action="input->destroy-confirm#check"]'
  end

  test "começa com a confirmação bloqueada e mostra Processando no envio" do
    assert_dom 'button.btn-danger[type="submit"][disabled][data-destroy-confirm-target="submit"]' \
               '[data-turbo-submits-with="Processando..."]', text: "Confirmar exclusão"
  end
end
