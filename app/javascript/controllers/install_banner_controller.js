import { Controller } from '@hotwired/stimulus'
import {
  INSTALLABLE_EVENT,
  hasInstallPrompt,
  isInAppBrowser,
  isIphone,
  isPhone,
  isStandalone,
  promptInstall,
} from '../pwa'
import { recentlyDismissed, storeDismissal } from '../dismissal'

const DISMISSED_KEY = 'install-banner-dismissed-at'
const DISMISS_DAYS = 30
const HEIGHT_PROPERTY = '--tt-install-banner-height'

// Faixa "Instalar o app" (layouts/_install_banner). Começa escondida e só
// aparece no celular quando dá para instalar: com o prompt do navegador
// (Android) ou com a instrução do menu Compartilhar (iPhone).
//
// Targets: prompt (texto e botão do prompt), ios (instrução do iPhone).
export default class extends Controller {
  static targets = ['prompt', 'ios']

  connect() {
    this.refresh = this.refresh.bind(this)
    window.addEventListener(INSTALLABLE_EVENT, this.refresh)
    // A altura muda com o texto e ao girar o celular; o body reserva esse
    // espaço (parts/_site) para a faixa fixa não cobrir o fim da página.
    this.resizeObserver = new ResizeObserver(() => this.publishHeight())
    this.resizeObserver.observe(this.element)
    this.refresh()
  }

  disconnect() {
    window.removeEventListener(INSTALLABLE_EVENT, this.refresh)
    this.resizeObserver.disconnect()
  }

  refresh() {
    if (!isPhone() || isStandalone() || recentlyDismissed(DISMISSED_KEY, DISMISS_DAYS))
      return this.hide()

    if (isIphone()) {
      if (isInAppBrowser()) this.hide()
      else this.show(this.iosTarget)
    } else if (hasInstallPrompt()) this.show(this.promptTarget)
    else this.hide()
  }

  // Recusar o prompt nativo vale como "Agora não": sem isso, o navegador
  // oferece de novo na carga seguinte e a faixa voltaria toda vez.
  async install() {
    this.hide()
    if ((await promptInstall()) === 'dismissed') storeDismissal(DISMISSED_KEY)
  }

  dismiss() {
    storeDismissal(DISMISSED_KEY)
    this.hide()
  }

  show(target) {
    this.promptTarget.hidden = target !== this.promptTarget
    this.iosTarget.hidden = target !== this.iosTarget
    this.element.hidden = false
  }

  hide() {
    this.element.hidden = true
  }

  publishHeight() {
    document.documentElement.style.setProperty(
      HEIGHT_PROPERTY,
      `${this.element.hidden ? 0 : this.element.offsetHeight}px`
    )
  }
}
