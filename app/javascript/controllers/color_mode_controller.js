import { Controller } from '@hotwired/stimulus'
import { STORAGE_KEY, applyMode, storeMode, storedMode } from '../color_mode'

// Menu de modo de cor do topo (layouts/_color_mode_menu). Cada opção é um
// botão com data-color-mode-mode-param; o ícone do botão do menu mostra o
// modo escolhido.
//
// Targets: option (os botões do menu).
export default class extends Controller {
  static targets = ['option']

  connect() {
    this.render(storedMode())
  }

  select({ params: { mode } }) {
    storeMode(mode)
    applyMode(mode)
    this.render(mode)
  }

  // Escolha feita em outra aba: o evento storage só chega às abas que não mudaram.
  sync({ key }) {
    if (key !== null && key !== STORAGE_KEY) return
    applyMode()
    this.render(storedMode())
  }

  render(mode) {
    let icon = null
    this.optionTargets.forEach((option) => {
      const active = option.dataset.colorModeModeParam === mode
      option.classList.toggle('active', active)
      option.setAttribute('aria-pressed', active)
      if (active) icon = option.querySelector('.bi')?.className
    })
    const toggleIcon = this.element.querySelector('[data-bs-toggle="dropdown"] .bi')
    if (icon && toggleIcon) toggleIcon.className = icon
  }
}
