# O banco guarda o HMAC do código, com chave derivada do secret_key_base: com só
# um milhão de códigos possíveis, um digest sem segredo (bcrypt, SHA) vazado
# seria quebrado por força bruta.
module User::EmailVerification
  extend ActiveSupport::Concern

  CODE_EXPIRES_IN = 15.minutes
  CODE_MAX_ATTEMPTS = 5

  included do
    before_update :reset_email_verification, if: :will_save_change_to_email_address?
  end

  def email_verified?
    email_verified_at.present?
  end

  # Devolve o código em claro, para o e-mail.
  def generate_email_verification_code!
    code = format("%06d", SecureRandom.random_number(1_000_000))
    update_columns(email_verification_code_digest: self.class.email_verification_digest(code),
                   email_verification_code_sent_at: Time.current, email_verification_attempts: 0)
    code
  end

  # Devolve :verified, :invalid, :expired, :too_many_attempts ou :missing (sem código pendente).
  def verify_email_code(code)
    return :missing if email_verification_code_digest.blank?
    return :too_many_attempts if email_verification_attempts_left.zero?
    return :expired if email_verification_code_expired?
    return :too_many_attempts unless count_email_verification_attempt

    if ActiveSupport::SecurityUtils.secure_compare(self.class.email_verification_digest(code.to_s.gsub(/\D/, "")),
                                                   email_verification_code_digest)
      mark_email_verified!
      :verified
    else
      :invalid
    end
  end

  def mark_email_verified!
    update_columns(email_verified_at: Time.current, email_verification_code_digest: nil,
                   email_verification_code_sent_at: nil, email_verification_attempts: 0)
  end

  def email_verification_attempts_left
    [ CODE_MAX_ATTEMPTS - email_verification_attempts, 0 ].max
  end

  def email_verification_code_expired?
    email_verification_code_sent_at.nil? || email_verification_code_sent_at < CODE_EXPIRES_IN.ago
  end

  class_methods do
    def email_verification_digest(code)
      key = Rails.application.key_generator.generate_key("email_verification_code")
      OpenSSL::HMAC.hexdigest("SHA256", key, code)
    end
  end

  private
    # Limite no WHERE do UPDATE: duas conferências simultâneas não passam de CODE_MAX_ATTEMPTS.
    def count_email_verification_attempt
      counted = self.class.where(id: id).where(email_verification_attempts: ...CODE_MAX_ATTEMPTS)
                    .update_all("email_verification_attempts = email_verification_attempts + 1")
      return false if counted.zero?

      self.email_verification_attempts += 1
      clear_attribute_changes([ :email_verification_attempts ])
      true
    end

    def reset_email_verification
      self.email_verified_at = nil
      self.email_verification_code_digest = nil
      self.email_verification_code_sent_at = nil
      self.email_verification_attempts = 0
    end
end
