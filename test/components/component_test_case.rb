# Base dos testes dos componentes `ui.*` (app/components/ui/).
#
# O próprio teste faz o papel da view (ActionView::TestCase), então `ui`,
# `tag`, `content_for` e `render(inline:)` funcionam direto. Para conferir o
# HTML com `assert_dom`, guarde-o com `render_ui`:
#
#   render_ui ui.button("Salvar", variant: :success)
#   assert_dom "button.btn.btn-success", text: "Salvar"
class ComponentTestCase < ActionView::TestCase
  include UiHelper

  # Na view de verdade vem do controller (helper_method do
  # RequestForgeryProtection); aqui o teste é a view. Usado pelo DestroyModal.
  def form_authenticity_token(...) = controller.send(:form_authenticity_token, ...)

  private

  # Guarda o HTML em @rendered, que o assert_dom lê, e o devolve.
  def render_ui(html)
    @rendered = html
  end
end
