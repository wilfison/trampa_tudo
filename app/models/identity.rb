# Conta de um provedor externo vinculada a um User. A conta é reconhecida pelo
# uid do provedor, nunca pelo e-mail: o e-mail da conta Google pode mudar de dono.
class Identity < ApplicationRecord
  GOOGLE = "google_oauth2"
  PROVIDERS = [ GOOGLE ].freeze

  belongs_to :user

  validates :provider, inclusion: { in: PROVIDERS }
  validates :uid, presence: true, uniqueness: { scope: :provider }
  validates :provider, uniqueness: { scope: :user_id }
end
