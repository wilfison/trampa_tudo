# frozen_string_literal: true

module AppConfig
  extend self

  def fetch(env_key, *credential_path)
    env_value = ENV[env_key]
    return env_value if env_value.present?

    cred = Rails.application.credentials.dig(*credential_path)
    return cred.to_s unless cred.nil?

    raise KeyError, "Missing config: ENV[#{env_key.inspect}] or credentials.#{credential_path.join(".")}"
  end

  def fetch_with_default(env_key, *credential_path, default:)
    fetch(env_key, *credential_path)
  rescue KeyError
    default
  end
end
