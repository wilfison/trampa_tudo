class User < ApplicationRecord
  include EmailVerification

  BIO_MAX_LENGTH = 280
  PASSWORD_MIN_LENGTH = 8
  # Celular brasileiro em E.164: +55, DDD (sem zero) e 9 seguido de oito dígitos.
  MOBILE_PHONE_FORMAT = /\A\+55[1-9]{2}9\d{8}\z/

  # Sem as validações do Rails: elas exigem o digest, e a conta criada pelo
  # Google não tem senha. As que o app usa foram refeitas abaixo; o
  # password_challenge ficou de fora porque nenhuma tela o usa.
  has_secure_password validations: false
  # O token padrão só depende da senha: com o e-mail nele, trocar o e-mail
  # invalida o link de redefinição já enviado ao endereço antigo.
  generates_token_for :password_reset, expires_in: ActiveModel::SecurePassword::DEFAULT_RESET_TOKEN_EXPIRES_IN do
    [ password_salt&.last(10), email_address ]
  end

  has_many :sessions, dependent: :destroy
  has_many :identities, dependent: :destroy
  has_many :job_postings, dependent: :destroy
  has_many :job_applications, dependent: :destroy
  has_many :reports, dependent: :delete_all
  has_many :push_subscriptions, dependent: :delete_all
  belongs_to :locality

  # O ON DELETE da FK zeraria só o actor_id: o IP e o nome ficariam no evento.
  before_destroy { AuditEvent.anonymize!(self) }

  normalizes :name, with: ->(name) { name.squish }
  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :phone, with: ->(phone) { normalize_phone(phone) }
  normalizes :bio, with: ->(bio) { bio.strip.presence }

  scope :active, -> { where(suspended_at: nil) }
  scope :suspended, -> { where.not(suspended_at: nil) }
  scope :admins, -> { where(admin: true) }
  # id desempata: a paginação por OFFSET precisa de ordem estável.
  scope :recent, -> { order(created_at: :desc, id: :desc) }
  scope :search, ->(term) {
    pattern = "%#{sanitize_sql_like(term.to_s.squish)}%"
    where("users.name ILIKE :pattern OR users.email_address ILIKE :pattern", pattern:)
  }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :phone, format: { with: MOBILE_PHONE_FORMAT, allow_nil: true, message: :mobile_phone }
  validates :bio, length: { maximum: BIO_MAX_LENGTH }
  validates :password, length: { minimum: PASSWORD_MIN_LENGTH }, allow_nil: true
  validates :password, confirmation: true, allow_nil: true
  # Na criação: seed ou rake task que esqueça a senha não cria conta sem forma
  # de entrar. Só a conta criada já com o vínculo do Google nasce sem senha.
  # :registration também: o cadastro salva com esse contexto, que pula as validações on: :create.
  validate :password_present, on: %i[ create registration ]
  # O bcrypt ignora o que passa de 72 bytes: a senha longa seria cortada sem aviso.
  validate :password_within_bcrypt_limit
  # password = nil apaga o digest: a conta perderia a senha sem ninguém pedir.
  validate :password_not_removed

  # Só o cadastro (por senha ou pelo Google) cobra o aceite: contas criadas antes
  # dos termos, por seed ou por rake task ficam com terms_accepted_at nulo.
  attribute :terms_of_service, :boolean
  validates :terms_of_service, acceptance: { allow_nil: false }, on: %i[ registration google_registration ]
  before_create -> { self.terms_accepted_at = Time.current }, if: :terms_of_service

  def suspended?
    suspended_at.present?
  end

  # Conta suspensa nem entra para ver o aviso, e o e-mail trocado e ainda não
  # confirmado pode ser de outra pessoa (erro de digitação).
  def notifiable?
    !suspended? && email_verified?
  end

  def suspend!
    transaction do
      update_columns(suspended_at: Time.current)
      sessions.destroy_all
    end
  end

  def reactivate!
    update_columns(suspended_at: nil)
  end

  def profile_complete?
    email_verified? && phone.present?
  end

  def password_set?
    password_digest.present?
  end

  def google_identity
    identities.find { it.provider == Identity::GOOGLE }
  end

  # Devolve false se a conta do Google já foi vinculada (a esta ou a outra conta)
  # no meio do caminho. O Google confirmou o e-mail: se for o desta conta, vale
  # como confirmado.
  def link_google_account(google_account)
    AuditEvent.record("identity.link", subject: self, actor: self) do
      Identity.create!(user: self, provider: Identity::GOOGLE, uid: google_account.uid).tap do
        mark_email_verified! if google_account.email == email_address && !email_verified?
      end
    end
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
    false
  end

  # Sem senha, o Google é a única forma de entrar.
  def can_unlink_identity?
    google_identity.present? && password_set?
  end

  # Sem digest, o has_secure_password responde na hora, e o tempo do login
  # revelaria quais e-mails são de conta sem senha. O bcrypt de mentira iguala.
  def authenticate_password(unencrypted_password)
    return super if password_set?

    cost = ActiveModel::SecurePassword.min_cost ? BCrypt::Engine::MIN_COST : BCrypt::Engine.cost
    BCrypt::Password.create(unencrypted_password.to_s, cost:)
    false
  end
  alias_method :authenticate, :authenticate_password

  # Só dígitos, com +55 na frente. Aceita o número com ou sem o 55 do país
  # (12 ou 13 dígitos começando com 55); vazio vira nil.
  def self.normalize_phone(phone)
    digits = phone.gsub(/\D/, "")
    return if digits.empty?

    digits = digits.delete_prefix("55") if digits.start_with?("55") && digits.length >= 12
    "+55#{digits}"
  end

  private
    def password_within_bcrypt_limit
      return if password.nil? || password.bytesize <= ActiveModel::SecurePassword::MAX_PASSWORD_LENGTH_ALLOWED

      errors.add(:password, :password_too_long)
    end

    def password_present
      errors.add(:password, :blank) unless password_set? || identities.any?
    end

    def password_not_removed
      errors.add(:password, :blank) if password_digest.nil? && password_digest_was.present?
    end
end
