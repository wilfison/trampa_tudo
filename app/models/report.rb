# Denúncia de vaga feita por um usuário. A moderação revisa todas as pendentes
# de uma vaga de uma vez (review!), na fila /admin/denuncias.
class Report < ApplicationRecord
  DETAILS_MAX_LENGTH = 500
  # Também os motivos do encerramento pela moderação (JobPosting#moderation_reason).
  REASONS = %w[ golpe ofensivo discriminacao falsa spam outro ].freeze

  belongs_to :job_posting
  belongs_to :user

  enum :reason, REASONS.index_by(&:itself), validate: { allow_nil: true }
  enum :status, %w[ pending resolved dismissed ].index_by(&:itself), default: "pending"

  scope :reviewed, -> { where.not(status: :pending) }
  # A fila ignora as pendentes de contas suspensas (quem abusou denunciando);
  # reativar a conta as devolve.
  scope :queued, -> { pending.joins(:user).merge(User.active) }

  normalizes :details, with: ->(details) { details.strip.presence }

  validates :reason, presence: true
  validates :details, presence: { if: :outro? }, length: { maximum: DETAILS_MAX_LENGTH }
  validate :not_own_job_posting
  validate :not_already_reported

  # until_id: a denúncia mais nova que o admin viu. Uma que chegue depois de a
  # fila abrir fica pendente, em vez de ser revisada sem ninguém ler. As de contas
  # suspensas, fora da fila, também: reativar a conta as devolve.
  def self.review!(job_posting, outcome, until_id:)
    raise ArgumentError, "resultado inválido: #{outcome.inspect}" unless outcome.in?(%w[ resolved dismissed ])

    now = Time.current
    job_posting.reports.queued.where(id: ..until_id).update_all(status: outcome, reviewed_at: now, updated_at: now)
  end

  private
    def not_own_job_posting
      errors.add(:base, :own_job_posting) if job_posting && job_posting.user_id == user_id
    end

    # O índice único em (job_posting_id, user_id) barra a corrida entre dois pedidos.
    def not_already_reported
      return unless new_record? && job_posting_id && user_id

      errors.add(:base, :already_reported) if Report.exists?(job_posting_id:, user_id:)
    end
end
