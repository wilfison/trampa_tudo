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
  if (event.request.mode !== 'navigate') return

  event.respondWith(fetch(event.request).catch(() => caches.match(OFFLINE_URL)))
})
