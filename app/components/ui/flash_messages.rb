module Ui
  # Mensagens do flash: `notice` em verde e `alert` em vermelho, as demais
  # chaves não aparecem. Flutuam no canto da tela (.notification); com
  # `inline: true` (login) ficam no fluxo da página.
  class FlashMessages < Base
    VARIANTS = { "notice" => :success, "alert" => :danger }.freeze

    def initialize(view, flash, inline: false)
      super(view)
      @flash = flash
      @inline = inline
    end

    def call
      safe_join(@flash.filter_map { |key, message| alert(key.to_s, message) })
    end

    private

    def alert(key, message)
      return unless VARIANTS.key?(key)

      ui.alert(view.simple_format(message, {}, wrapper_tag: "div"),
               variant: VARIANTS[key], dismissible: true, class: [ "d-flex", ("notification" unless @inline) ])
    end
  end
end
