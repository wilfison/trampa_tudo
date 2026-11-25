module RequiresCompleteProfile
  extend ActiveSupport::Concern

  included do
    helper_method :next_profile_step_path, :profile_pending_message, :show_profile_pending_alert?
  end

  class_methods do
    def require_complete_profile(**options)
      before_action :require_complete_profile, **options
    end
  end

  private
    def require_complete_profile
      if Current.user.profile_complete?
        clear_profile_completion_return
      else
        session[:return_to_after_completing_profile] = return_url_after_completing_profile
        redirect_to next_profile_step_path(Current.user), alert: profile_pending_message(Current.user),
                                                          status: :see_other
      end
    end

    # POST e DELETE não têm rota GET para voltar; o controller pode trocar o destino.
    def return_url_after_completing_profile
      (request.get? || request.head?) ? request.url : root_url
    end

    def completing_profile?
      session.key?(:return_to_after_completing_profile)
    end

    def clear_profile_completion_return
      session.delete(:return_to_after_completing_profile)
    end

    # Próximo passo de quem foi barrado; com o perfil completo, volta ao que fazia.
    def redirect_to_next_profile_step(user, **)
      if user.profile_complete?
        redirect_to clear_profile_completion_return || root_url, **
      else
        redirect_to next_profile_step_path(user), **
      end
    end

    def next_profile_step_path(user)
      user.email_verified? ? edit_profile_path : email_verification_path
    end

    # O perfil só resolve o celular: lá o alerta some depois de confirmar o e-mail.
    def show_profile_pending_alert?
      return false unless authenticated? && !Current.user.profile_complete?

      case controller_name
      when "email_verifications" then false
      when "profiles" then !Current.user.email_verified?
      else true
      end
    end

    def profile_pending_message(user)
      steps = []
      steps << "confirme seu e-mail" unless user.email_verified?
      steps << "informe seu celular" if user.phone.blank?
      "Para publicar vagas e se candidatar, #{steps.to_sentence}."
    end
end
