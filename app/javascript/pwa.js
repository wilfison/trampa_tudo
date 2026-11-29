// Registro do service worker e prompt de instalação do PWA. O
// beforeinstallprompt chega uma vez por carga de página, mas o Turbo troca o
// <body> a cada navegação: o evento fica guardado aqui, fora do controller da
// faixa (install_banner_controller), que se reconecta a cada página.
export const INSTALLABLE_EVENT = 'pwa:installable'

let deferredPrompt = null

// O convite para instalar é só do celular, por decisão de produto: o
// preventDefault também tira o convite nativo do tablet (a mini-barra do
// Chrome). O ícone de instalar da barra de endereço do desktop continua.
window.addEventListener('beforeinstallprompt', (event) => {
  event.preventDefault()
  if (!isPhone()) return

  deferredPrompt = event
  window.dispatchEvent(new CustomEvent(INSTALLABLE_EVENT))
})

// Instalado pelo menu do navegador, sem a faixa: o evento faz a faixa sumir.
window.addEventListener('appinstalled', () => {
  deferredPrompt = null
  window.dispatchEvent(new CustomEvent(INSTALLABLE_EVENT))
})

if ('serviceWorker' in navigator) {
  window.addEventListener('load', () => {
    navigator.serviceWorker.register('/service-worker.js', { scope: '/' }).catch(() => {
      // Sem service worker o app segue funcionando, só não instala nem tem página offline.
    })
  })
}

export function hasInstallPrompt() {
  return deferredPrompt !== null
}

// O prompt só pode ser usado uma vez: depois dele, o navegador manda outro
// beforeinstallprompt se ainda der para instalar. Devolve a escolha do
// usuário ('accepted' ou 'dismissed'), ou null sem prompt.
export async function promptInstall() {
  const event = deferredPrompt
  deferredPrompt = null
  if (!event) return null

  event.prompt()
  const choice = await event.userChoice
  return choice?.outcome ?? null
}

export function isStandalone() {
  return (
    window.matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true
  )
}

// O convite para instalar é só para celular: tablet e desktop ficam de fora.
// O Android põe "Mobile" no user agent só no celular, não no tablet.
export function isPhone() {
  return /Android.+Mobile|iPhone|iPod/.test(window.navigator.userAgent)
}

// No iPhone nenhum navegador tem beforeinstallprompt (todos usam o WebKit): lá
// só dá para instalar pelo menu Compartilhar.
export function isIphone() {
  return /iPhone|iPod/.test(window.navigator.userAgent)
}

// Navegador embutido de app (Instagram, Facebook, Messenger, Line, TikTok,
// LinkedIn, Snapchat): no iPhone ele não tem "Adicionar à Tela de Início",
// então a instrução estaria errada.
export function isInAppBrowser() {
  return /FBAN|FBAV|FB_IAB|Instagram|Line\/|BytedanceWebview|musical_ly|LinkedInApp|Snapchat/.test(
    window.navigator.userAgent
  )
}
