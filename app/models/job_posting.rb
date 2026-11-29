# Vaga. O município vem da localidade (locality.municipality), sem coluna própria.
class JobPosting < ApplicationRecord
  TITLE_MAX_LENGTH = 120
  DESCRIPTION_MAX_LENGTH = 5000
  SALARY_MAX_LENGTH = 100
  SLUG_MAX_LENGTH = 60
  # Em dias. Toda vaga tem prazo, para nenhuma ficar aberta para sempre.
  DEFAULT_DURATION = 30
  MAX_DURATION = 60
  # Dias antes do fim do prazo em que o dono recebe o lembrete para renovar.
  DEADLINE_REMINDER_DAYS = 3
  # Só avisa o vencimento de vaga vencida há até uma semana: cobre os dias em que
  # o job não rodou sem avisar, no primeiro deploy, as vagas vencidas há meses.
  EXPIRATION_NOTICE_WINDOW = 7
  # Título pesa mais que a descrição no ts_rank. Igual à da migration que criou a coluna.
  SEARCH_VECTOR_SQL = "setweight(to_tsvector('portuguese', unaccent(coalesce(title, ''))), 'A') || " \
                      "setweight(to_tsvector('portuguese', unaccent(coalesce(description, ''))), 'B')".freeze
  SEARCH_QUERY_SQL = "websearch_to_tsquery('portuguese', unaccent(?))".freeze
  NOT_MODERATED = { closed_by_admin: false, moderation_reason: nil, moderation_note: nil }.freeze

  belongs_to :user
  belongs_to :locality
  belongs_to :category
  # delete_all: um DELETE só, sem carregar cada candidatura (o :destroy dava N+1 ao
  # excluir a conta). JobApplication não tem callbacks, e o counter_cache fica na
  # própria vaga que está sendo apagada.
  has_many :job_applications, dependent: :delete_all
  has_many :reports, dependent: :delete_all

  # Valores em string, legíveis no banco. Com validate: true, um valor fora da
  # lista vira erro de validação em vez de ArgumentError.
  enum :employment_type, { clt: "clt", temporario: "temporario", freela: "freela", bico: "bico", diaria: "diaria" },
       validate: true
  enum :work_mode, { presencial: "presencial", remoto: "remoto", hibrido: "hibrido" }, validate: true
  enum :moderation_reason, Report::REASONS.index_by(&:itself), prefix: :moderation, validate: { allow_nil: true }

  normalizes :title, with: ->(title) { title.squish }
  normalizes :description, with: ->(description) { description.strip }
  normalizes :salary, with: ->(salary) { salary.strip.presence }
  # O navegador manda a quebra de linha do textarea como \r\n, mas o maxlength conta 1.
  normalizes :moderation_note, with: ->(note) { note.gsub("\r\n", "\n").strip.presence }

  validates :title, presence: true, length: { maximum: TITLE_MAX_LENGTH }
  validates :description, presence: true, length: { maximum: DESCRIPTION_MAX_LENGTH }
  validates :salary, length: { maximum: SALARY_MAX_LENGTH }
  # Só ao encerrar: as vagas encerradas pela moderação antes do motivo existir ficam sem ele.
  validates :moderation_reason, presence: true, if: -> { closed_by_admin? && closed_by_admin_changed? }
  validates :moderation_note, length: { maximum: Report::DETAILS_MAX_LENGTH }

  attribute :deadline_on, :date, default: -> { Date.current + DEFAULT_DURATION }
  validates :deadline_on, presence: true
  # Só quando o prazo muda: editar o título de uma vaga vencida não pode falhar pelo prazo antigo.
  validate :deadline_within_range, if: :deadline_on_changed?

  # unaccent não é IMMUTABLE, então a coluna não pode ser gerada pelo banco: quem
  # muda título ou descrição sem callback (update_all, insert_all) chama refresh_search_vectors.
  before_save :refresh_search_vector, if: -> { title_changed? || description_changed? }

  # id desempata: a paginação por OFFSET precisa de ordem estável.
  scope :recent, -> { order(created_at: :desc, id: :desc) }
  # Esconde as vagas de contas suspensas e as encerradas pela moderação.
  scope :visible, -> { joins(:user).merge(User.active).where(closed_by_admin: false) }
  scope :open, -> { where(closed_at: nil).where(deadline_on: Date.current..) }
  # Encerradas (pelo dono ou pela moderação) ou com o prazo vencido: o contrário de open.
  scope :finished, -> { where.not(closed_at: nil).or(where(deadline_on: ...Date.current)) }
  # *_for guarda o prazo do último aviso: o prazo renovado é outro e volta a avisar.
  scope :awaiting_deadline_reminder, -> {
    open.where(deadline_on: ..Date.current + DEADLINE_REMINDER_DAYS)
        .where("job_postings.deadline_reminded_for IS DISTINCT FROM job_postings.deadline_on")
  }
  scope :awaiting_expiration_notice, -> {
    where(closed_at: nil, deadline_on: (Date.current - EXPIRATION_NOTICE_WINDOW)...Date.current)
      .where("job_postings.expiration_notified_for IS DISTINCT FROM job_postings.deadline_on")
  }
  # Mais relevantes primeiro; recent desempata. Termo só de stopwords ("de", "para")
  # dá tsquery vazia, que não casa com nada: aí a busca não filtra.
  scope :search, ->(term) {
    where("numnode(#{SEARCH_QUERY_SQL}) = 0 OR job_postings.search_vector @@ #{SEARCH_QUERY_SQL}", term, term)
      .order(Arel.sql(sanitize_sql_array([ "ts_rank(job_postings.search_vector, #{SEARCH_QUERY_SQL}) DESC", term ])))
      .recent
  }

  def self.refresh_search_vectors
    update_all("search_vector = #{SEARCH_VECTOR_SQL}")
  end

  delegate :municipality, to: :locality

  # /vagas/123-titulo-da-vaga. O id vem primeiro porque é o que o find lê
  # ("123-titulo".to_i): o título pode mudar sem quebrar o link antigo.
  def to_param
    return unless (id = super)

    [ id, title.to_s.parameterize.truncate(SLUG_MAX_LENGTH, separator: "-", omission: "").delete_suffix("-") ].compact_blank.join("-")
  end

  def closed?
    closed_at.present?
  end

  def expired?
    deadline_on < Date.current
  end

  def open?
    !closed? && !expired?
  end

  # Os candidatos ainda não sabem que a vaga acabou: aberta, ou vencida dentro da
  # janela do aviso de vencimento (a vencida há meses eles nem lembram mais). Uma
  # vez por prazo: encerrar, renovar e encerrar de novo no mesmo dia não repete.
  def closure_notice_due?
    return false if closed? || closure_notified_for == deadline_on

    open? || deadline_on >= Date.current - EXPIRATION_NOTICE_WINDOW
  end

  def closure_notified!
    update_columns(closure_notified_for: deadline_on)
  end

  # Encerrada (pelo dono ou pela moderação) vence o prazo vencido.
  def status
    if closed? then :closed
    elsif expired? then :expired
    else :open
    end
  end

  # Renovar nunca encurta um prazo mais longo que o padrão.
  # Vaga encerrada pela moderação só o admin reabre (reopen!).
  def renewable?
    return false if closed_by_admin?

    closed? || deadline_on < Date.current + DEFAULT_DURATION
  end

  # O dono não apaga a vaga que a moderação encerrou (as denúncias revisadas sumiriam junto)
  # nem a que já tem candidato (a candidatura sumiria da lista de quem se candidatou).
  # Conta também as candidaturas de contas suspensas, que podem ser reativadas.
  def deletable_by_owner?
    !closed_by_admin? && job_applications.none?
  end

  # Mantém a data de quem encerrou primeiro.
  def close!
    update!(closed_at: closed_at || Time.current)
  end

  def close_by_admin!(reason:, note: nil)
    update!(closed_at: closed_at || Time.current, closed_by_admin: true, moderation_reason: reason,
            moderation_note: note)
  end

  # Mantém o prazo: vaga reaberta com prazo vencido fica vencida.
  def reopen!
    update!(closed_at: nil, **NOT_MODERATED)
  end

  def renew!
    update!(closed_at: nil, deadline_on: Date.current + DEFAULT_DURATION, **NOT_MODERATED)
  end

  private
    # Título e descrição entram como colunas de um SELECT: a expressão é a mesma do UPDATE em massa.
    def refresh_search_vector
      self.search_vector = self.class.connection.select_value(
        self.class.sanitize_sql_array([
          "SELECT #{SEARCH_VECTOR_SQL} FROM (SELECT :title::text AS title, :description::text AS description) AS job_posting",
          { title:, description: }
        ])
      )
    end

    def deadline_within_range
      return if deadline_on.nil?

      if deadline_on < Date.current
        errors.add(:deadline_on, :in_past)
      elsif deadline_on > Date.current + MAX_DURATION
        errors.add(:deadline_on, :too_far, count: MAX_DURATION)
      end
    end
end
