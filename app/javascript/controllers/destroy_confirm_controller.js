import { Controller } from '@hotwired/stimulus'

// Modal de confirmação de exclusão (Ui::DestroyModal), aberto pelo
// ui.destroy_button, que põe no botão o data-form-action com o caminho do
// DELETE.
//
// Targets: form, input (campo onde se digita "excluir"), submit.
// Escuta: show.bs.modal (aponta o form para o data-form-action do botão que
// abriu), shown.bs.modal (foca o campo) e hidden.bs.modal (limpa o campo e
// volta o form para "#"). O botão só libera com "excluir" exato.
export default class extends Controller {
  static targets = ['form', 'input', 'submit']

  static WORD = 'excluir'

  connect() {
    this.submitLabel = this.submitTarget.textContent
  }

  prepare(event) {
    const action = event.relatedTarget?.dataset.formAction
    if (action) this.formTarget.setAttribute('action', action)
    this.reset()
  }

  focus() {
    this.inputTarget.focus()
  }

  check() {
    this.submitTarget.disabled = this.inputTarget.value !== this.constructor.WORD
  }

  clear() {
    this.reset()
    this.formTarget.setAttribute('action', '#')
  }

  // O data-turbo-submits-with troca o texto do botão por "Processando..."
  // durante o envio; reabrir o modal parte sempre do texto original.
  reset() {
    this.inputTarget.value = ''
    this.submitTarget.disabled = true
    this.submitTarget.textContent = this.submitLabel
  }
}
