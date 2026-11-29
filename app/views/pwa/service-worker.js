// Só a página offline fica em cache: as páginas do app têm dados do usuário
// (perfil, candidatos) e não podem ficar guardadas no aparelho.
// Mudou public/offline.html? Suba a versão: o navegador só instala o service
// worker de novo (e refaz o cache) quando este arquivo muda.
const CACHE = 'tt-offline-v1'
const OFFLINE_URL = '/offline.html'
const PRECACHE = [OFFLINE_URL, '/icon.svg']

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches
      .open(CACHE)
      // cache: 'reload' pula o cache HTTP: em produção o public/ vai com max-age de 1 ano, e
      // a versão nova do CACHE guardaria a página offline antiga.
      .then((cache) => cache.addAll(PRECACHE.map((url) => new Request(url, { cache: 'reload' }))))
      .then(() => self.skipWaiting())
  )
})

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(keys.filter((key) => key !== CACHE).map((key) => caches.delete(key)))
      )
      .then(() => self.clients.claim())
  )
})

self.addEventListener('fetch', (event) => {
  const { request } = event
  // POST fica com a página de erro do navegador, que oferece reenviar: o "Tentar de
  // novo" da página offline recarregaria o endereço com GET e perderia o formulário.
  if (request.method !== 'GET') return

  if (request.mode === 'navigate') {
    event.respondWith(fetch(request).catch(() => caches.match(OFFLINE_URL)))
  } else if (isPrecached(request)) {
    // O logo da página offline: sem rede, só o cache o tem.
    event.respondWith(fetch(request).catch(() => caches.match(request, { ignoreSearch: true })))
  }
})

function isPrecached(request) {
  const url = new URL(request.url)
  return url.origin === self.location.origin && PRECACHE.includes(url.pathname)
}

// Aviso do PushNotificationJob: { title, body, path, tag } (Notification#push_message).
self.addEventListener('push', (event) => {
  // Payload que não é JSON (um teste pelo DevTools): mostra mesmo assim, senão o
  // Chrome põe no lugar o aviso genérico de "site atualizado em segundo plano".
  let message = {}
  try {
    message = event.data ? event.data.json() : {}
  } catch {
    message = { body: event.data.text() }
  }
  event.waitUntil(
    self.registration.showNotification(message.title || 'Trampa Tudo', {
      body: message.body,
      icon: '/icon-192.png',
      tag: message.tag,
      // Com a mesma tag, a notificação nova substitui a anterior: renotify faz o aparelho avisar de novo.
      renotify: Boolean(message.tag),
      data: { path: message.path || '/' },
    })
  )
})

// Foca a aba que já está no endereço do aviso, ou abre uma nova. Nunca navega
// outra aba do app: ela pode estar no meio de um formulário (uma vaga sendo escrita).
self.addEventListener('notificationclick', (event) => {
  event.notification.close()
  // Só caminhos do próprio app: o payload nunca leva o usuário para outro site.
  const url = new URL(event.notification.data?.path || '/', self.location.origin)
  if (url.origin !== self.location.origin) return

  event.waitUntil(
    self.clients.matchAll({ type: 'window' }).then((windows) => {
      const open = windows.find((client) => client.url === url.href)
      return open ? open.focus() : self.clients.openWindow(url.href)
    })
  )
})
