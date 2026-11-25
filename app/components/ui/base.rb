module Ui
  # Base dos componentes `ui.*` (regra em docs/componentes-ui.md).
  #
  # Cada componente recebe o view_context e as opções no construtor e monta o
  # HTML em #call, só com tag.*, link_to e safe_join. #render executa o bloco
  # do chamador antes de #call: o bloco recebe o componente, preenche os slots
  # (`card.footer do ... end`) e o que sobra vira `content`.
  class Base
    # Define slots: `footer { ... }` (ou `footer(html)`) guarda o conteúdo,
    # `footer?` diz se foi preenchido e `slot_content(:footer)` o devolve.
    # O setter devolve nil para não imprimir nada quando chamado com `=`.
    def self.slot(*names)
      names.each do |name|
        define_method(name) do |content = nil, &block|
          slots[name] = block ? view.capture(&block) : content
          nil
        end

        define_method(:"#{name}?") { slots[name].present? }
      end
    end

    def initialize(view)
      @view = view
    end

    def render(&block)
      @content = view.capture(self, &block) if block
      call
    end

    def call
      raise NotImplementedError, "#{self.class.name} precisa implementar #call"
    end

    private

    attr_reader :view, :content

    delegate :tag, :safe_join, :link_to, to: :view

    def ui = view.ui

    def slots
      @slots ||= {}
    end

    def slot_content(name)
      slots[name]
    end

    # Atributos da tag: classes do componente antes das do chamador, sem
    # repetir, e `data:` do componente mesclado com o do chamador (que vence).
    def html_attributes(base_classes, html_options, **component_attributes)
      options = html_options.symbolize_keys
      classes = view.token_list(base_classes, options.delete(:class))
      data = data_keys(component_attributes.delete(:data)).merge(data_keys(options.delete(:data)))

      attributes = { class: classes.presence }.merge(component_attributes, options)
      attributes[:data] = data if data.any?
      attributes.compact
    end

    # `bs-target` e `bs_target` viram a mesma chave, para o chamador poder
    # trocar um data do componente escrevendo de qualquer jeito.
    def data_keys(data)
      (data || {}).to_h { |key, value| [ key.to_s.tr("-", "_").to_sym, value ] }
    end

    # Sem url, <button>; com url, link; com url e `method`, form nativo
    # (button_to), que não vira um GET quando aberto em nova aba. O
    # data-turbo-confirm fica no botão, que o Turbo lê como submitter. Não use
    # dentro de outro form: form aninhado é HTML inválido e o botão enviaria o
    # form de fora.
    def link_or_button(url, body, attributes, type: :button, form_class: "d-inline-block", turbo: true)
      data = attributes.fetch(:data, {})
      raise ArgumentError, "method só funciona com url" if data[:method] && url.nil?
      return tag.button(body, **attributes, type: type) if url.nil?
      return link_to(url, **attributes, data: turbo ? data : data.merge(turbo: false)) { body } unless data[:method]

      form = turbo ? {} : { data: { turbo: false } }
      view.button_to(url, **attributes.except(:rel), data: data.except(:method), method: data[:method],
                                                     form_class: form_class, form: form) { body }
    end

    # Valida opção enumerada (variant, size, style...). Aceita String ou Symbol.
    def fetch_option(name, value, allowed)
      return value if value.nil? && allowed.include?(nil)

      option = value.to_s.to_sym
      return option if allowed.include?(option)

      raise ArgumentError,
            "#{name} inválido: #{value.inspect} (aceitos: #{allowed.compact.map(&:inspect).join(', ')})"
    end

    # Ícone + texto separados por um espaço; ícone em String (contorno) ou
    # Hash ({ name:, style: :fill }).
    def with_icon(icon, text)
      return text if icon.blank?

      icon_html = icon.is_a?(Hash) ? ui.icon(icon[:name], style: icon.fetch(:style, :outline)) : ui.icon(icon)
      text.blank? ? icon_html : safe_join([ icon_html, text ], " ")
    end
  end
end
