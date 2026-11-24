module Ui
  # Badge de status em pílula, com o fundo suave e o texto forte da cor do
  # tema (utilitários *-subtle e *-emphasis do Bootstrap 5.3).
  class Badge < Base
    VARIANTS = %i[primary secondary success danger warning info light dark].freeze

    def initialize(view, text, variant: :secondary, icon: nil, **html_options)
      super(view)
      @text = text
      @variant = fetch_option(:variant, variant, VARIANTS)
      @icon = icon
      @html_options = html_options
    end

    def call
      classes = [ "badge rounded-pill", "bg-#{@variant}-subtle", "text-#{@variant}-emphasis",
                 "border border-#{@variant}-subtle" ]
      tag.span(with_icon(@icon, @text), **html_attributes(classes, @html_options))
    end
  end
end
