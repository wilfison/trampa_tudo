module Ui
  # Ícone do Bootstrap Icons (npm). `style: :fill` usa a versão preenchida
  # (`bi-<nome>-fill`), que só existe para parte dos ícones: confira em
  # https://icons.getbootstrap.com.
  class Icon < Base
    STYLES = %i[outline fill].freeze

    def initialize(view, name, style: :outline, **html_options)
      super(view)
      @name = name
      @style = fetch_option(:style, style, STYLES)
      @html_options = html_options
    end

    def call
      name = @style == :fill ? "bi-#{@name}-fill" : "bi-#{@name}"
      tag.i(**html_attributes([ "bi", name ], @html_options, 'aria-hidden': true))
    end
  end
end
