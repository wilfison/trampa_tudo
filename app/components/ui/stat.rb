module Ui
  # Número de resumo (home do admin): rótulo, valor e uma linha de apoio.
  # Com `url:`, o bloco todo vira link.
  class Stat < Base
    def initialize(view, label:, value:, icon: nil, url: nil, hint: nil, **html_options)
      super(view)
      @label = label
      @value = value
      @icon = icon
      @url = url
      @hint = hint
      @html_options = html_options
    end

    def call
      body = safe_join([
        tag.div(with_icon(@icon, @label), class: "stat-label"),
        tag.div(view.number_with_delimiter(@value), class: "stat-value"),
        (tag.div(@hint, class: "stat-hint") if @hint.present?)
      ].compact)
      classes = [ "stat", @url && "stat-link" ]
      return link_to(@url, **html_attributes(classes, @html_options)) { body } if @url

      tag.div(body, **html_attributes(classes, @html_options))
    end
  end
end
