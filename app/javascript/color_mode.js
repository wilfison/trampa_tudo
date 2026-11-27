// Modo de cor (Bootstrap 5.3): "auto" segue o sistema; "light" e "dark" fixam.
// A escolha fica no localStorage do navegador. O mesmo cálculo roda inline no
// <head> do layout antes do CSS, para a página não piscar no modo errado.
export const STORAGE_KEY = 'color-mode'
export const MODES = ['auto', 'light', 'dark']

const darkQuery = () => window.matchMedia('(prefers-color-scheme: dark)')

export function storedMode() {
  try {
    const mode = localStorage.getItem(STORAGE_KEY)
    return MODES.includes(mode) ? mode : 'auto'
  } catch {
    return 'auto'
  }
}

export function storeMode(mode) {
  try {
    if (mode === 'auto') localStorage.removeItem(STORAGE_KEY)
    else localStorage.setItem(STORAGE_KEY, mode)
  } catch {
    // Navegação privada sem storage: vale só até recarregar.
  }
}

export function resolvedMode(mode = storedMode()) {
  if (mode !== 'auto') return mode
  return darkQuery().matches ? 'dark' : 'light'
}

export function applyMode(mode = storedMode()) {
  const resolved = resolvedMode(mode)
  document.documentElement.setAttribute('data-bs-theme', resolved)
  const themeColor = document.querySelector('meta[name="theme-color"]')
  if (themeColor) themeColor.content = themeColor.dataset[resolved]
}

// O Turbo troca as <meta> do <head> a cada visita, e o script inline do layout
// não roda de novo: sem isso, o theme-color voltaria ao claro.
document.addEventListener('turbo:render', () => applyMode())

// Com "auto", a troca do tema do sistema vale na hora.
darkQuery().addEventListener('change', () => {
  if (storedMode() === 'auto') applyMode('auto')
})
