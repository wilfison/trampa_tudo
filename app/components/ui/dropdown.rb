module Ui
  # Menu de ações do Bootstrap: botão de toggle e `ul.dropdown-menu`. O bloco
  # recebe o menu e imprime os filhos com `=` na ordem:
  #
  #   = ui.dropdown(label: "Mais", icon: "three-dots", menu_end: true) do |menu|
  #     = menu.header "Vaga"
  #     = menu.item "Duplicar", duplicate_job_path(@job), icon: "copy", method: :post
  #     = menu.divider
  #
  # Item sem url vira <button> (abrir modal, action Stimulus).
  #
  # `icon_only: true` mostra só o ícone, sem a seta, com o label no title e no
  # aria-label; `fixed: true` posiciona o menu fixo na tela, para não ser
  # cortado por um contêiner com overflow (tabela); `toggle_class:` soma
  # classes ao botão.
  class Dropdown < Base
    # true/false chegam como Boolean; viram :true/:false para validar junto.
    AUTO_CLOSE = [ nil, :true, :false, :inside, :outside ].freeze

    def initialize(view, label:, icon: nil, variant: :default, size: nil, menu_end: false, auto_close: nil,
                   icon_only: false, fixed: false, toggle_class: nil, **html_options)
      super(view)
      raise ArgumentError, "icon_only precisa de icon" if icon_only && icon.blank?

      @toggle_options = { variant: variant, size: size, icon: icon }
      @label = label
      @icon_only = icon_only
      @fixed = fixed
      @toggle_class = toggle_class
      @menu_end = menu_end
      @auto_close = fetch_option(:auto_close, auto_close, AUTO_CLOSE)
      @html_options = html_options
    end

    def call
      tag.div(**html_attributes("btn-group", @html_options)) do
        menu = tag.ul(content, class: [ "dropdown-menu", ("dropdown-menu-end" if @menu_end) ])
        safe_join([ toggle, menu ])
      end
    end

    def item(label = nil, url = nil, icon: nil, method: nil, confirm: nil, active: false, disabled: false,
             **html_options, &block)
      body = with_icon(icon, block ? view.capture(&block) : label)
      attributes = html_attributes([ "dropdown-item", ("active" if active), ("disabled" if disabled) ], html_options,
                                   'aria-current': (true if active), 'aria-disabled': (true if disabled),
                                   data: { method: method, turbo_confirm: confirm }.compact)
      tag.li(link_or_button(url, body, attributes, form_class: "d-block"))
    end

    def header(label)
      tag.li(tag.h6(label, class: "dropdown-header"))
    end

    def divider
      tag.li(tag.hr(class: "dropdown-divider"))
    end

    private

    def toggle
      classes = [ @toggle_class, ("dropdown-toggle" unless @icon_only) ]
      label = @icon_only ? { title: @label, 'aria-label': @label } : {}
      ui.button((@label unless @icon_only), **@toggle_options, **label, class: classes, 'aria-expanded': "false",
                                                                        data: toggle_data)
    end

    def toggle_data
      popper = { strategy: "fixed" }.to_json if @fixed
      { bs_toggle: "dropdown", bs_auto_close: @auto_close, bs_popper_config: popper }.compact
    end
  end
end
