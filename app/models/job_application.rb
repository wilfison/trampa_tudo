# Candidatura em um clique: sem mensagem nem currículo. O dono da vaga decide
# quem contatar pelo perfil do candidato (nome, localidade e bio).
class JobApplication < ApplicationRecord
  belongs_to :job_posting, counter_cache: true
  belongs_to :user

  # Esconde as candidaturas de contas suspensas.
  scope :visible, -> { joins(:user).merge(User.active) }

  validate :not_own_job_posting
  validate :not_already_applied
  validate :job_posting_open, on: :create

  private
    def not_own_job_posting
      errors.add(:base, :own_job_posting) if job_posting && job_posting.user_id == user_id
    end

    # Em :base para a mensagem sair inteira ("Você já..."). O índice único
    # em (job_posting_id, user_id) barra a corrida entre dois pedidos.
    def not_already_applied
      return unless new_record? && job_posting_id && user_id

      errors.add(:base, :already_applied) if JobApplication.exists?(job_posting_id:, user_id:)
    end

    def job_posting_open
      errors.add(:base, :job_posting_closed) if job_posting && !job_posting.open?
    end
end
