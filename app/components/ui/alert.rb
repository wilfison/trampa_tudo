module Ui
  # Alerta do Bootstrap. `icon: true` usa o ícone da variante, uma String usa
  # o ícone informado; `dismissible: true` põe o botão de fechar.
  class Alert < Base
    ICONS = {
      info: "info-circle", success: "check-circle", warning: "exclamation-triangle",
      danger: "x-circle", primary: "info-circle", secondary: "info-circle"
    }.freeze

    def initialize(view, message = nil, variant: :info, icon: nil, dismissible: false, **html_options)
      super(view)
      @message = message
      @variant = fetch_option(:variant, variant, ICONS.keys)
      @icon = icon == true ? ICONS[@variant] : icon
      @dismissible = dismissible
      @html_options = html_options
    end

    def call
      classes = [ "alert", "alert-#{@variant}", ("alert-dismissible fade show" if @dismissible) ]
      tag.div(**html_attributes(classes, @html_options, role: "alert")) do
        safe_join([ (ui.icon(@icon, class: "me-2") if @icon), content.presence || @message, close_button ].compact)
      end
    end

    private

    def close_button
      return unless @dismissible

      tag.button(type: "button", class: "btn-close", data: { bs_dismiss: "alert" }, 'aria-label': "Fechar")
    end
  end
end
