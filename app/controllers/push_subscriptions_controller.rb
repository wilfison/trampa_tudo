# Assinatura de Web Push do navegador, enviada pelo app/javascript/push.js em JSON.
class PushSubscriptionsController < ApplicationController
  # O push.js só reenvia quando a sessão não tem assinatura (login novo) ou a chave
  # mudou: o limite só barra abuso.
  rate_limit to: 60, within: 1.hour, only: :create, by: -> { Current.user.id }, with: -> { head :too_many_requests }

  def create
    subscription = PushSubscription.find_or_initialize_by(endpoint: subscription_params[:endpoint])
    keys = { p256dh_key: subscription_params.dig(:keys, :p256dh), auth_key: subscription_params.dig(:keys, :auth) }
    # O mesmo navegador com outro login passa a avisar a conta nova, e ele manda as
    # mesmas chaves. Chaves diferentes são outro navegador tentando tomar o endpoint
    # (as chaves só existem no aparelho dono dele e no banco).
    return head :unprocessable_content if subscription.persisted? && subscription.user != Current.user &&
                                          keys != subscription.slice(:p256dh_key, :auth_key).symbolize_keys

    subscription.assign_attributes(user: Current.user, session: Current.session, user_agent: request.user_agent, **keys)
    head(subscription.save ? :no_content : :unprocessable_content)
  rescue ActiveRecord::RecordNotUnique
    # Duas abas assinando ao mesmo tempo: a outra já gravou.
    head :no_content
  end

  def destroy
    Current.user.push_subscriptions.where(endpoint: params.expect(:endpoint)).delete_all
    head :no_content
  end

  private
    # Pedido do fetch: o redirect para o login não serve.
    def request_authentication
      head :unauthorized
    end

    def subscription_params
      params.expect(subscription: [ :endpoint, { keys: [ :p256dh, :auth ] } ])
    end
end
