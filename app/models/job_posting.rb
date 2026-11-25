# Vaga. O município vem da localidade (locality.municipality), sem coluna própria.
class JobPosting < ApplicationRecord
  TITLE_MAX_LENGTH = 120
  DESCRIPTION_MAX_LENGTH = 5000
  SALARY_MAX_LENGTH = 100
  # Em dias. Toda vaga tem prazo, para nenhuma ficar aberta para sempre.
  DEFAULT_DURATION = 30
  MAX_DURATION = 60

  belongs_to :user
  belongs_to :locality
  belongs_to :category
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

  attribute :deadline_on, :date, default: -> { Date.current + DEFAULT_DURATION }
  validates :deadline_on, presence: true
  # Só quando o prazo muda: editar o título de uma vaga vencida não pode falhar pelo prazo antigo.
  validate :deadline_within_range, if: :deadline_on_changed?

  # id desempata: a paginação por OFFSET precisa de ordem estável.
  scope :recent, -> { order(created_at: :desc, id: :desc) }
  # Esconde as vagas de contas suspensas.
  scope :visible, -> { joins(:user).merge(User.active) }
  scope :open, -> { where(closed_at: nil).where(deadline_on: Date.current..) }

  delegate :municipality, to: :locality

  def closed?
    closed_at.present?
  end

  def expired?
    deadline_on < Date.current
  end

  def open?
    !closed? && !expired?
  end

  # Encerrada pelo dono vence o prazo vencido.
  def status
    if closed? then :closed
    elsif expired? then :expired
    else :open
    end
  end

  # Renovar nunca encurta um prazo mais longo que o padrão.
  def renewable?
    closed? || deadline_on < Date.current + DEFAULT_DURATION
  end

  def close!
    update!(closed_at: Time.current)
  end

  def renew!
    update!(closed_at: nil, deadline_on: Date.current + DEFAULT_DURATION)
  end

  private
    def deadline_within_range
      return if deadline_on.nil?

      if deadline_on < Date.current
        errors.add(:deadline_on, :in_past)
      elsif deadline_on > Date.current + MAX_DURATION
        errors.add(:deadline_on, :too_far, count: MAX_DURATION)
      end
    end
end
