module Ui
  # Modal de exclusão, aberto pelo ui.destroy_button: exige digitar "excluir"
  # (controller destroy-confirm). Entra na página uma vez, por
  # `ui.destroy_modal`, e sai no `yield :modals` do layout.
  #
  # O form nasce com action="#" e o controller aponta o destino ao abrir, por
  # isso o token é o global, que vale para qualquer caminho: o de um form só
  # valeria para o "#". O Turbo envia o DELETE por fetch: o controller do app
  # responde com `redirect_to ..., status: :see_other`.
  class DestroyModal < Base
    ID = "modal-destroy-confirm".freeze
    INPUT_ID = "confirm_destroy_input".freeze
    ACTIONS = "show.bs.modal->destroy-confirm#prepare shown.bs.modal->destroy-confirm#focus " \
              "hidden.bs.modal->destroy-confirm#clear".freeze

    def call
      dialog = tag.div(tag.div(safe_join([ header, form ]), class: "modal-content"), class: "modal-dialog")
      tag.div(dialog, id: ID, class: "modal fade", tabindex: "-1",
                      aria: { hidden: "true", labelledby: "#{ID}-title" },
                      data: { controller: "destroy-confirm", action: ACTIONS })
    end

    private

    def header
      title = tag.h5("Tem certeza que deseja remover este item?", class: "modal-title", id: "#{ID}-title")
      close = tag.button(type: "button", class: "btn-close", 'aria-label': "Fechar", data: { bs_dismiss: "modal" })
      tag.div(safe_join([ title, close ]), class: "modal-header")
    end

    def form
      view.form_tag("#", method: :delete, authenticity_token: view.form_authenticity_token,
                         data: { destroy_confirm_target: "form" }) { safe_join([ body, footer ]) }
    end

    def body
      warning = safe_join([ tag.strong("Atenção:"), "Esta ação não poderá ser desfeita." ], " ")
      tag.div(safe_join([ ui.alert(warning, variant: :danger), confirmation ]), class: "modal-body")
    end

    def confirmation
      label = tag.label('Digite "excluir" para confirmar:', class: "form-label", for: INPUT_ID)
      input = tag.input(type: "text", class: "form-control", id: INPUT_ID, value: "", required: true,
                        autocomplete: "off",
                        data: { destroy_confirm_target: "input", action: "input->destroy-confirm#check" })
      tag.div(safe_join([ label, input ]), class: "mb-3")
    end

    def footer
      cancel = ui.button("Cancelar", variant: :secondary, data: { bs_dismiss: "modal" })
      submit = ui.button("Confirmar exclusão",
                         variant: :danger, type: :submit, disabled: true,
                         data: { turbo_submits_with: "Processando...", destroy_confirm_target: "submit" })
      tag.div(safe_join([ cancel, submit ]), class: "modal-footer justify-content-between")
    end
  end
end
