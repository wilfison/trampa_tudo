# Trilha de auditoria: quem fez o quê e quando. Só inserção; o alvo é guardado
# sem FK e com o rótulo copiado, para o evento sobreviver à exclusão dele.
class AuditEvent < ApplicationRecord
  RETENTION = 1.year
  ACCOUNT_RETENTION = 6.months

  ACTIONS = {
    "user.suspend" => "Suspendeu a conta",
    "user.reactivate" => "Reativou a conta",
    "job_posting.close_by_admin" => "Encerrou a vaga pela moderação",
    "job_posting.reopen_by_admin" => "Reabriu a vaga",
    "job_posting.remove" => "Removeu a vaga",
    "reports.resolve" => "Resolveu as denúncias da vaga",
    "reports.dismiss" => "Descartou as denúncias da vaga",
    "category.create" => "Criou a categoria",
    "category.update" => "Editou a categoria",
    "category.destroy" => "Removeu a categoria",
    "session.create" => "Entrou na conta",
    "password.reset" => "Redefiniu a senha",
    "account.email_change" => "Trocou o e-mail",
    "account.destroy" => "Excluiu a conta",
    "identity.link" => "Vinculou a conta do Google",
    "identity.unlink" => "Desvinculou a conta do Google"
  }.freeze
  ACCOUNT_ACTIONS = %w[ session.create password.reset account.email_change account.destroy identity.link
                        identity.unlink ].freeze

  belongs_to :actor, class_name: "User", optional: true
  belongs_to :subject, polymorphic: true, optional: true

  validates :action, inclusion: { in: ACTIONS.keys }

  # id desempata: a paginação por OFFSET precisa de ordem estável.
  scope :recent, -> { order(created_at: :desc, id: :desc) }
  scope :involving, ->(user_id) { where(actor_id: user_id).or(about_record("User", user_id)) }
  scope :about, ->(record) { about_record(record.class.base_class.name, record.id) }
  scope :about_record, ->(type, id) { where(subject_type: type, subject_id: id) }
  scope :between, ->(from, to) { where(created_at: from&.beginning_of_day..to&.end_of_day) }
  scope :expired, -> {
    where(action: ACCOUNT_ACTIONS, created_at: ...ACCOUNT_RETENTION.ago).or(where(created_at: ...RETENTION.ago))
  }

  # Com bloco, a ação e o evento vão na mesma transação, e o evento só é gravado
  # se o bloco devolver algo verdadeiro (um save que falha não deixa registro).
  # O alvo é lido depois do bloco: o id de um registro novo só existe ali.
  def self.record(action, subject: nil, actor: Current.user, ip_address: Current.ip_address, **metadata)
    transaction do
      result = block_given? ? yield : true
      if result
        create!(action:, actor:, ip_address:, metadata:, subject_type: subject&.class&.base_class&.name,
                subject_id: subject&.id, subject_label: label_for(subject))
      end
      result
    end
  end

  # LGPD: na exclusão da conta saem os eventos de conta da pessoa; nos demais
  # ficam o fato e a data, sem o autor, o IP e o nome.
  def self.anonymize!(user)
    involving(user.id).where(action: ACCOUNT_ACTIONS).delete_all
    where(actor_id: user.id).update_all(actor_id: nil, ip_address: nil)
    about(user).update_all(subject_label: nil)
  end

  def self.label_for(subject)
    # Conta excluída não deixa o nome no evento da própria exclusão.
    return if subject.nil? || (subject.is_a?(User) && subject.destroyed?)

    subject.try(:title) || subject.try(:name)
  end

  def action_label
    ACTIONS.fetch(action, action)
  end

  def readonly?
    persisted?
  end
end
