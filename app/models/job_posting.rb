# Vaga. O município vem da localidade (locality.municipality), sem coluna própria.
class JobPosting < ApplicationRecord
  TITLE_MAX_LENGTH = 120
  DESCRIPTION_MAX_LENGTH = 5000
  SALARY_MAX_LENGTH = 100

  belongs_to :user
  belongs_to :locality
  # delete_all: um DELETE só, sem carregar cada candidatura (o :destroy dava N+1 ao
  # excluir a conta). JobApplication não tem callbacks, e o counter_cache fica na
  # própria vaga que está sendo apagada.
  has_many :job_applications, dependent: :delete_all

  # Valores em string, legíveis no banco. Com validate: true, um valor fora da
  # lista vira erro de validação em vez de ArgumentError.
  enum :employment_type, { clt: "clt", temporario: "temporario", freela: "freela", bico: "bico", diaria: "diaria" },
       validate: true
  enum :work_mode, { presencial: "presencial", remoto: "remoto", hibrido: "hibrido" }, validate: true

  normalizes :title, with: ->(title) { title.squish }
  normalizes :description, with: ->(description) { description.strip }
  normalizes :salary, with: ->(salary) { salary.strip.presence }

  validates :title, presence: true, length: { maximum: TITLE_MAX_LENGTH }
  validates :description, presence: true, length: { maximum: DESCRIPTION_MAX_LENGTH }
  validates :salary, length: { maximum: SALARY_MAX_LENGTH }

  scope :recent, -> { order(created_at: :desc) }
  # Esconde as vagas de contas suspensas.
  scope :visible, -> { joins(:user).merge(User.active) }

  delegate :municipality, to: :locality
end
