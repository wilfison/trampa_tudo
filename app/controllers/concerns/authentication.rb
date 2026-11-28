module Authentication
  extend ActiveSupport::Concern

  # Telas por onde passa quem voltou do Google: login (e a senha esquecida) para
  # vincular, conclusão do cadastro, vínculo pelo perfil e os textos legais.
  GOOGLE_FLOW_CONTROLLERS = %w[ omniauth_callbacks google_registrations google_identities sessions passwords
                                legal ].freeze

  included do
    before_action :require_authentication
    # Antes do require_authentication: o redirect dele para o login pararia a requisição antes do descarte.
    prepend_before_action :discard_pending_google_account_outside_flow
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      resume_session
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    def find_session_by_cookie
      return unless cookies.signed[:session_id]

      Session.resumable.find_by(id: cookies.signed[:session_id])&.tap { |session| refresh_session(session) }
    end

    def refresh_session(session)
      return unless session.refresh_due?

      session.touch
      write_session_cookie(session)
    end

    # O cookie vence junto com a sessão no banco.
    def write_session_cookie(session)
      cookies.signed[:session_id] = { value: session.id, httponly: true, same_site: :lax, expires: Session::LIFETIME }
    end

    def request_authentication
      session[:return_to_after_authenticating] = request.url
      redirect_to new_session_path
    end

    def after_authentication_url
      session.delete(:return_to_after_authenticating) || root_url
    end

    # Conta do Google que voltou do login e ainda não virou conta nem vínculo. Fica só
    # na sessão do Rails (cookie cifrado), nunca num campo do formulário.
    def store_pending_google_account(google_account)
      session[:pending_google_account] = google_account.to_session
    end

    def pending_google_account
      GoogleAccount.from_session(session[:pending_google_account])
    end

    def clear_pending_google_account
      session.delete(:pending_google_account)
    end

    # Quem sai do fluxo larga os dados: num computador compartilhado, a próxima pessoa
    # não conclui o cadastro de outra. O prefetch do Turbo (hover num link) não conta.
    def discard_pending_google_account_outside_flow
      return unless session.key?(:pending_google_account) && request.get?
      return if request.headers["X-Sec-Purpose"] == "prefetch" || controller_name.in?(GOOGLE_FLOW_CONTROLLERS)

      clear_pending_google_account
    end

    # Os dados do Google pendentes saem em todo login: no computador compartilhado,
    # não podem ficar para a próxima pessoa que entrar.
    def start_new_session_for(user)
      clear_profile_completion_return
      clear_pending_google_account
      AuditEvent.record("session.create", subject: user, actor: user) do
        user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip)
      end.tap do |session|
        Current.session = session
        write_session_cookie(session)
      end
    end

    def terminate_session
      clear_profile_completion_return
      clear_pending_google_account
      Current.session.destroy
      cookies.delete(:session_id)
    end
end
