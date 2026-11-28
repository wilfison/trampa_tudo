# Sessão de login. Vence depois de LIFETIME sem uso; cada uso renova o prazo.
class Session < ApplicationRecord
  LIFETIME = 30.days
  # Renova no máximo uma vez por dia, para não gravar no banco a cada pedido.
  REFRESH_INTERVAL = 1.day

  belongs_to :user

  scope :unexpired, -> { where(updated_at: LIFETIME.ago..) }
  scope :expired, -> { where(updated_at: ...LIFETIME.ago) }
  # Suspender a conta derruba o acesso mesmo com cookie válido.
  scope :resumable, -> { unexpired.joins(:user).merge(User.active) }

  def refresh_due?
    updated_at < REFRESH_INTERVAL.ago
  end
end
