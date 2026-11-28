module Ui
  # Catálogo dos componentes: `ui.<nome>` nas views (helper `ui`, UiHelper).
  # Componente novo ganha uma classe nesta pasta e um método aqui.
  class Builder
    def initialize(view)
      @view = view
    end

    # ui.icon("check"), ui.icon("star", style: :fill, class: "me-1")
    def icon(...) = Icon.new(@view, ...).render

    # ui.badge("Aberta", variant: :success), ui.badge("Encerrada", icon: "lock")
    def badge(...) = Badge.new(@view, ...).render

    # ui.avatar(user.name, seed: user.id), ui.avatar("Maria Souza", size: :lg)
    def avatar(...) = Avatar.new(@view, ...).render

    # ui.button("Editar", url: path, icon: "pencil"), ui.button("Salvar", variant: :success, type: :submit)
    def button(*, **, &) = Button.new(@view, *, **).render(&)

    # ui.card(title: "X") { |card| card.actions { ... }; card.footer { ... } }
    def card(**, &) = Card.new(@view, **).render(&)

    # ui.section(title: "Contato", badge: ...) { ... } (seção de formulário)
    def section(**, &) = Section.new(@view, **).render(&)

    # ui.page_header(title: "Vagas", icon: "briefcase") { |header| header.actions { ... } }
    def page_header(**, &) = PageHeader.new(@view, **).render(&)

    # ui.page_toolbar { |toolbar| toolbar.start { filtro }; toolbar.actions { botão } }
    def page_toolbar(**, &) = PageToolbar.new(@view, **).render(&)

    # ui.alert("Atenção", variant: :warning, icon: true, dismissible: true)
    def alert(*, **, &) = Alert.new(@view, *, **).render(&)

    # ui.flash_messages(flash), ui.flash_messages(flash, inline: true)
    def flash_messages(...) = FlashMessages.new(@view, ...).render

    # ui.pagination(@pagy) (depois da lista; nada com uma página só)
    def pagination(...) = Pagination.new(@view, ...).render

    # ui.dropdown(label: "Mais") { |menu| menu.item("Editar", path) }
    def dropdown(**, &) = Dropdown.new(@view, **).render(&)

    # ui.stat(label: "Vagas abertas", value: 12, icon: "briefcase", url: path, hint: "3 nesta semana")
    def stat(...) = Stat.new(@view, ...).render

    # ui.destroy_button(job_path(@job)), ui.destroy_button(path, size: :sm)
    def destroy_button(...) = DestroyButton.new(@view, ...).render

    # Põe o modal de exclusão no `yield :modals` do layout, uma vez por página.
    # Chamado pelo ui.destroy_button.
    def destroy_modal
      return if @destroy_modal

      @destroy_modal = true
      @view.content_for(:modals, DestroyModal.new(@view).render)
      nil
    end
  end
end
