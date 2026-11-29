// "Agora não" guardado no localStorage por alguns dias (faixa de instalar,
// convite do push). Sem storage (navegação privada), o aviso volta na próxima carga.
const DAY = 24 * 60 * 60 * 1000

export function storeDismissal(key) {
  try {
    localStorage.setItem(key, String(Date.now()))
  } catch {
    // Sem storage: nada a guardar.
  }
}

export function recentlyDismissed(key, days) {
  try {
    const dismissedAt = Number(localStorage.getItem(key))
    return dismissedAt > 0 && Date.now() - dismissedAt < days * DAY
  } catch {
    return false
  }
}
