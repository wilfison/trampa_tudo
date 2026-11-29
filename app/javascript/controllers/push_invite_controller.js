import { Controller } from '@hotwired/stimulus'
import { recentlyDismissed, storeDismissal } from '../dismissal'
import { enablePush, pushState } from '../push'

const DISMISSED_KEY = 'push-invite-dismissed-at'
const DISMISS_DAYS = 30

// Convite para ativar o push logo depois de publicar uma vaga ou se candidatar
// (layouts/_push_invite, posto pelo flash[:push_invite]). Começa escondido e só
// aparece se o push ainda não foi ativado nem recusado neste navegador.
//
// Targets: offer (texto e botões), done (confirmação depois de ativar).
export default class extends Controller {
  static targets = ['offer', 'done']

  async connect() {
    if (recentlyDismissed(DISMISSED_KEY, DISMISS_DAYS)) return
    if ((await pushState()) === 'off') this.element.hidden = false
  }

  async enable() {
    try {
      const state = await enablePush()
      if (state !== 'on') return this.dismiss()
      this.offerTarget.hidden = true
      this.doneTarget.hidden = false
    } catch {
      this.element.hidden = true
    }
  }

  dismiss() {
    storeDismissal(DISMISSED_KEY)
    this.element.hidden = true
  }
}
