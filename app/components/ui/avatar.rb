module Ui
  # Círculo com as iniciais da pessoa. Sem nome, mostra o ícone de usuário.
  # Aceita um e-mail no lugar do nome (usuário sem nome cadastrado).
  # `seed:` (o id da pessoa) escolhe a cor: a mesma pessoa tem sempre a mesma.
  class Avatar < Base
    SIZES = %i[xs sm md lg xl].freeze
    HUES = %w[primary success danger warning info secondary].freeze
    # Fortes antes das suaves, para ids seguidos não caírem no mesmo tom.
    COLORS = (HUES.map { |hue| "text-bg-#{hue}" } + HUES.map { |hue| "bg-#{hue}-subtle text-#{hue}-emphasis" }).freeze

    def initialize(view, name, size: :md, seed: nil, **html_options)
      super(view)
      @name = name.to_s.strip
      @size = fetch_option(:size, size, SIZES)
      @seed = seed
      @html_options = html_options
    end

    def call
      classes = [ "avatar", "avatar-#{@size}", color ]
      accessible = initials.present? ? { role: "img", 'aria-label': @name } : {}

      tag.span(initials.presence || ui.icon("person", class: "me-0"),
               **html_attributes(classes, @html_options, **accessible))
    end

    private

    def color
      @seed.nil? ? COLORS.first : COLORS[@seed.to_i % COLORS.size]
    end

    def initials
      @initials ||= begin
        words = @name.split("@").first.to_s.scan(/[[:alnum:]]+/)
        [ words.first, (words.last if words.many?) ].compact.map { |word| word[0].upcase }.join
      end
    end
  end
end
