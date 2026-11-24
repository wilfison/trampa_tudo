module Ui
  # Card com cabeçalho (título h2 à esquerda, slot `actions` à direita),
  # corpo e slot `footer`. `body: false` põe o bloco direto no card (tabela ou
  # list-group colados na borda).
  class Card < Base
    slot :actions, :footer

    def initialize(view, title: nil, body: true, **html_options)
      super(view)
      @title = title
      @body = body
      @html_options = html_options
    end

    def call
      view.content_tag(wrapper_tag, **html_attributes(wrapper_classes, @html_options)) do
        safe_join([ header, body, (tag.div(slot_content(:footer), class: "card-footer") if footer?) ].compact)
      end
    end

    private

    def wrapper_tag = :div

    def wrapper_classes = "card"

    # Conteúdo ao lado do título (Section põe o badge aqui).
    def title_extras = nil

    # Título (com os extras colados nele) à esquerda e ações à direita. Cada
    # lado é um bloco só, para o space-between do .card-header-flex não
    # espalhar vários botões pelo cabeçalho.
    def header
      return if @title.nil? && !actions?

      parts = [ heading, (tag.div(slot_content(:actions), class: "d-flex gap-2 ms-auto") if actions?) ]
      tag.div(safe_join(parts.compact), class: "card-header card-header-flex")
    end

    def heading
      return if @title.nil?

      title = tag.h2(@title, class: "card-title")
      extras = title_extras
      extras ? tag.div(safe_join([ title, extras ]), class: "d-flex align-items-center gap-2") : title
    end

    def body
      @body ? tag.div(content, class: "card-body") : content
    end
  end
end
