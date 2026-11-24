# Ponto de entrada dos componentes de UI: `= ui.card(title: "X") do ... end`.
# Catálogo em Ui::Builder (app/components/ui/) e regra de uso em
# docs/componentes-ui.md.
module UiHelper
  def ui
    @ui ||= Ui::Builder.new(self)
  end
end
