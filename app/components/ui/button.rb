module Ui
  # Botão ou link com cara de botão. Padrão neutro (btn-default): a ação
  # principal da tela vai em :primary, Salvar em :success e Excluir em
  # :outline_danger. `variant: nil` deixa a cor para o `class:` do chamador.
  # Com `url:` e `method:` gera um form (button_to); `form_class:` troca a
  # classe dele (`d-block` para o botão ocupar a linha). `confirm:` pede
  # confirmação pelo Turbo (data-turbo-confirm) antes de seguir o link ou
  # enviar o form. `turbo: false` tira o link ou o form do Turbo (data-turbo
  # no form, onde o Turbo decide se intercepta o envio).
  class Button < Base
    COLORS = %i[default primary secondary success danger warning info].freeze
    VARIANTS = [ nil, :link, *COLORS, *COLORS.map { |color| :"outline_#{color}" } ].freeze
    SIZES = [ nil, :sm, :lg ].freeze

    def initialize(view, label = nil, variant: :default, size: nil, icon: nil, url: nil,
                   method: nil, confirm: nil, type: :button, form_class: "d-inline-block", turbo: true,
                   **html_options)
      super(view)
      @label = label
      @variant = fetch_option(:variant, variant, VARIANTS)
      @size = fetch_option(:size, size, SIZES)
      @icon = icon
      @url = url
      @type = type
      @form_class = form_class
      @turbo = turbo
      @data = { method: method, turbo_confirm: confirm }.compact
      @html_options = html_options
    end

    def call
      link_or_button(@url, with_icon(@icon, content.presence || @label), attributes, type: @type,
                                                                                     form_class: @form_class,
                                                                                     turbo: @turbo)
    end

    private

    def attributes
      classes = [ "btn", @variant && "btn-#{@variant.to_s.tr('_', '-')}", @size && "btn-#{@size}" ]
      html_attributes(classes, @html_options, data: @data)
    end
  end
end
