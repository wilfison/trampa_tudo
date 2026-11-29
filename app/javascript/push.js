// Assinatura de Web Push deste navegador. A chave pública VAPID, o endereço do
// servidor, o id da conta e se a sessão já tem assinatura vêm da
// <meta name="push-public-key"> (layouts/_head), que só existe com login e com
// as chaves configuradas.
import { isIphone, isStandalone } from './pwa'

// Contas que ativaram o push neste navegador. A assinatura do navegador fica
// depois de sair da conta (a do servidor, presa à sessão, some): só quem ativou
// aqui ganha de volta o push ao entrar, e não a próxima pessoa no mesmo aparelho.
const ENABLED_USERS_KEY = 'push-enabled-users'

function config() {
  const meta = document.querySelector('meta[name="push-public-key"]')
  if (!meta) return null

  return {
    key: meta.content,
    url: meta.dataset.url,
    user: meta.dataset.user,
    subscribed: meta.dataset.subscribed === 'true',
  }
}

export function isPushSupported() {
  return 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window
}

// unavailable (sem login ou sem chaves), ios-needs-install, unsupported, denied, off ou on.
export async function pushState() {
  const settings = config()
  if (!settings) return 'unavailable'
  // No iPhone o push só existe no app instalado na tela de início (iOS 16.4+).
  if (isIphone() && !isStandalone()) return 'ios-needs-install'
  if (!isPushSupported()) return 'unsupported'
  if (Notification.permission === 'denied') return 'denied'
  if (Notification.permission !== 'granted') return 'off'

  const subscription = await currentSubscription()
  return subscription && (settings.subscribed || enabledHere(settings.user)) ? 'on' : 'off'
}

// Só depois de um clique: o navegador recusa (ou passa a esconder) o pedido de
// permissão que aparece sozinho.
export async function enablePush() {
  const permission = await Notification.requestPermission()
  if (permission !== 'granted') return permission === 'denied' ? 'denied' : 'off'

  const subscription = await subscribe(await activeRegistration())
  await send('POST', { subscription: subscription.toJSON() })
  rememberUser(config().user, true)
  return 'on'
}

// Primeiro o navegador: se o DELETE falhar, o servidor só descobre no próximo envio
// (o serviço de push responde 410 e a assinatura é apagada). Na ordem inversa, uma
// falha no unsubscribe deixaria o navegador assinado, e o syncPush religaria o push.
export async function disablePush() {
  rememberUser(config().user, false)
  const subscription = await currentSubscription()
  if (subscription) {
    const { endpoint } = subscription
    await subscription.unsubscribe()
    await send('DELETE', { endpoint })
  }
  return 'off'
}

// Em cada página: religa o push de quem o ativou neste navegador depois de entrar
// de novo (a assinatura do servidor some com a sessão) e, se a chave do servidor
// mudou, assina de novo com ela.
export async function syncPush() {
  const settings = config()
  if (!settings || !isPushSupported() || Notification.permission !== 'granted') return
  // Com assinatura no servidor, a sessão já mostrou que ativou: basta a chave nova.
  if (settings.subscribed) {
    if (!(await keyChanged(settings.key))) return
  } else if (!enabledHere(settings.user)) {
    return
  }

  const registration = await activeRegistration()
  if (!(await registration.pushManager.getSubscription())) return

  await send('POST', { subscription: (await subscribe(registration)).toJSON() })
}

// Sem service worker registrado (o register falhou), o serviceWorker.ready nunca
// resolve: o botão ficaria preso. Sem registro, ou se ele não ativar em 10 s, é erro.
async function activeRegistration() {
  if (!(await navigator.serviceWorker.getRegistration()))
    throw new Error('push: sem service worker')

  return Promise.race([
    navigator.serviceWorker.ready,
    new Promise((_, reject) =>
      setTimeout(() => reject(new Error('push: service worker não ativou')), 10000)
    ),
  ])
}

async function currentSubscription() {
  // getRegistration, e não ready: sem service worker registrado, o ready nunca resolve.
  const registration = await navigator.serviceWorker.getRegistration()
  return registration ? registration.pushManager.getSubscription() : null
}

async function keyChanged(key) {
  const subscription = await currentSubscription()
  return Boolean(subscription) && !usesKey(subscription, key)
}

async function subscribe(registration) {
  const { key } = config()
  const existing = await registration.pushManager.getSubscription()
  if (existing && usesKey(existing, key)) return existing
  if (existing) await existing.unsubscribe()

  return registration.pushManager.subscribe({
    userVisibleOnly: true,
    applicationServerKey: decodeKey(key),
  })
}

async function send(method, body) {
  const token = document.querySelector('meta[name="csrf-token"]')?.content
  const response = await fetch(config().url, {
    method,
    headers: {
      'Content-Type': 'application/json',
      Accept: 'application/json',
      'X-CSRF-Token': token,
    },
    body: JSON.stringify(body),
    credentials: 'same-origin',
  })
  if (!response.ok) throw new Error(`push: ${method} respondeu ${response.status}`)
}

function enabledUsers() {
  try {
    return JSON.parse(localStorage.getItem(ENABLED_USERS_KEY)) || []
  } catch {
    return []
  }
}

function enabledHere(user) {
  return enabledUsers().includes(user)
}

function rememberUser(user, enabled) {
  const others = enabledUsers().filter((id) => id !== user)
  try {
    localStorage.setItem(ENABLED_USERS_KEY, JSON.stringify(enabled ? [...others, user] : others))
  } catch {
    // Sem storage: o push volta a ser oferecido em vez de religar sozinho.
  }
}

function usesKey(subscription, key) {
  const current = subscription.options?.applicationServerKey
  if (!current) return true

  const expected = decodeKey(key)
  const actual = new Uint8Array(current)
  return (
    actual.length === expected.length && actual.every((byte, index) => byte === expected[index])
  )
}

// A chave vem em base64 url-safe sem padding; o pushManager quer os bytes.
function decodeKey(key) {
  const base64 = (key + '='.repeat((4 - (key.length % 4)) % 4))
    .replace(/-/g, '+')
    .replace(/_/g, '/')
  return Uint8Array.from(atob(base64), (char) => char.charCodeAt(0))
}
