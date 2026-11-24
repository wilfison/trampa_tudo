module Ui
  # Barra entre o cabeçalho e o conteúdo da página: slot `start` à esquerda
  # (filtro, busca) e slot `actions` à direita (ação principal). O lado direito
  # leva ms-auto para ficar à direita mesmo sem o esquerdo. Slot vazio não gera
  # o div; sem nenhum slot, a barra não sai. O corpo do bloco é ignorado.
  class PageToolbar < Base
    slot :start, :actions

    def initialize(view, **html_options)
      super(view)
      @html_options = html_options
    end

    def call
      return ActiveSupport::SafeBuffer.new unless start? || actions?

      tag.div(**html_attributes("page-toolbar", @html_options)) do
        safe_join([ (tag.div(slot_content(:start)) if start?),
                   (tag.div(slot_content(:actions), class: "ms-auto") if actions?) ].compact)
      end
    end
  end
end
