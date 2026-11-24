module Ui
  # Botão Excluir: abre o modal de confirmação (Ui::DestroyModal), que exige
  # digitar "excluir" e envia o DELETE para o caminho em data-form-action.
  class DestroyButton < Base
    MODAL = "##{DestroyModal::ID}".freeze
    ICON = "trash".freeze

    def initialize(view, url, label: "Excluir", data: {}, **html_options)
      super(view)
      @url = url
      @label = label
      @data = data
      @html_options = html_options
    end

    def call
      ui.destroy_modal
      ui.button(@label, variant: :outline_danger, icon: ICON, **@html_options,
                        data: { bs_toggle: "modal", bs_target: MODAL, form_action: @url }.merge(@data))
    end
  end
end
