import { Controller } from '@hotwired/stimulus'
import { disablePush, enablePush, pushState } from '../push'

// Seção "Notificações neste aparelho" do perfil (profiles/_push_notifications).
// Cada estado do push.js tem um bloco (data-state) e só o do estado atual aparece.
//
// Targets: state (um por estado), error (falha ao ativar ou desativar), button.
export default class extends Controller {
  static targets = ['state', 'error', 'button']

  async connect() {
    this.show(await pushState())
  }

  async enable() {
    await this.run(enablePush)
  }

  async disable() {
    await this.run(disablePush)
  }

  async run(action) {
    this.buttonTargets.forEach((button) => (button.disabled = true))
    this.errorTarget.hidden = true
    try {
      this.show(await action())
    } catch {
      this.errorTarget.hidden = false
      this.show(await pushState())
    } finally {
      this.buttonTargets.forEach((button) => (button.disabled = false))
    }
  }

  show(state) {
    this.element.hidden = state === 'unavailable'
    this.stateTargets.forEach((target) => (target.hidden = target.dataset.state !== state))
  }
}
