// Entry point for the build script in your package.json
import '@hotwired/turbo-rails'
import './pwa'
import { syncPush } from './push'
import './controllers'
import 'bootstrap'

// No turbo:load, e não no load: entrar na conta é um formulário do Turbo, que não
// dispara o load, e a sessão nova precisa receber a assinatura.
document.addEventListener('turbo:load', () => {
  syncPush().catch(() => {
    // Sem rede ou assinatura recusada: o aparelho só fica sem push até a próxima página.
  })
})
