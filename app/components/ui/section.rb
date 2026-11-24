module Ui
  # Seção de formulário num card próprio (`section.card.form-section`), com o
  # título e um badge opcional no cabeçalho.
  class Section < Card
    def initialize(view, title:, badge: nil, **html_options)
      super(view, title: title, **html_options)
      @badge = badge
    end

    private

    def wrapper_tag = :section

    def wrapper_classes = "card form-section"

    def title_extras = @badge
  end
end
