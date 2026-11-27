module Ui
  # Navegação entre páginas de um Pagy (pagy 43, nav do Bootstrap). Com uma
  # página só, não desenha nada. Os links mantêm os outros parâmetros da query.
  class Pagination < Base
    def initialize(view, pagy)
      super(view)
      @pagy = pagy
    end

    def call
      return if @pagy.last <= 1

      tag.div(@pagy.series_nav(:bootstrap, classes: "pagination justify-content-center flex-wrap").html_safe, class: "mt-3") # rubocop:disable Rails/OutputSafety
    end
  end
end
