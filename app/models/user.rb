class User < ApplicationRecord
  include EmailVerification

  BIO_MAX_LENGTH = 280
  PASSWORD_MIN_LENGTH = 8
  # Celular brasileiro em E.164: +55, DDD (sem zero) e 9 seguido de oito dígitos.
  MOBILE_PHONE_FORMAT = /\A\+55[1-9]{2}9\d{8}\z/

  has_secure_password
  # O token padrão só depende da senha: com o e-mail nele, trocar o e-mail
  # invalida o link de redefinição já enviado ao endereço antigo.
  generates_token_for :password_reset, expires_in: ActiveModel::SecurePassword::DEFAULT_RESET_TOKEN_EXPIRES_IN do
    [ password_salt&.last(10), email_address ]
  end

  has_many :sessions, dependent: :destroy
  has_many :job_postings, dependent: :destroy
  has_many :job_applications, dependent: :destroy
  has_many :reports, dependent: :delete_all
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

  # Só o cadastro (save(context: :registration)) cobra o aceite: contas criadas
  # antes dos termos, por seed ou por rake task ficam com terms_accepted_at nulo.
  attribute :terms_of_service, :boolean
  validates :terms_of_service, acceptance: { allow_nil: false }, on: :registration
  before_create -> { self.terms_accepted_at = Time.current }, if: :terms_of_service

  def suspended?
    suspended_at.present?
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

  # Só dígitos, com +55 na frente. Aceita o número com ou sem o 55 do país
  # (12 ou 13 dígitos começando com 55); vazio vira nil.
  def self.normalize_phone(phone)
    digits = phone.gsub(/\D/, "")
    return if digits.empty?

    digits = digits.delete_prefix("55") if digits.start_with?("55") && digits.length >= 12
    "+55#{digits}"
  end
end
