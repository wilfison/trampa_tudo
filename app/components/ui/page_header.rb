module Ui
  # Cabeçalho da página: h1 com ícone, título e badge, subtítulo opcional e o
  # slot `actions` à direita. Define também o <title> da aba
  # (`content_for(:title)`, lido pelo layout): o próprio título ou
  # `tab_title`, quando a aba precisa de outro texto.
  class PageHeader < Base
    slot :actions

    def initialize(view, title:, icon: nil, badge: nil, subtitle: nil, tab_title: nil, **html_options)
      super(view)
      @title = title
      @icon = icon
      @badge = badge
      @subtitle = subtitle
      @tab_title = tab_title || title
      @html_options = html_options
    end

    def call
      view.content_for(:title) { @tab_title }
      tag.header(**html_attributes("page-header", @html_options)) do
        safe_join([ heading, (tag.div(slot_content(:actions), class: "page-actions") if actions?) ].compact)
      end
    end

    private

    def heading
      title = tag.h1(safe_join([ (ui.icon(@icon) if @icon), tag.span(@title), @badge ].compact), class: "page-title")
      subtitle = tag.p(@subtitle, class: "page-subtitle") if @subtitle.present?
      tag.div(safe_join([ title, subtitle ].compact))
    end
  end
end
