require "test_helper"

class PushSubscriptionsControllerTest < ActionDispatch::IntegrationTest
  ENDPOINT = "https://fcm.googleapis.com/fcm/send/aparelho-1".freeze

  test "sem login responde 401, sem redirecionar" do
    post push_subscription_path, params: subscription_params, as: :json

    assert_response :unauthorized
  end

  test "grava a assinatura presa à sessão de login" do
    sign_in_as users(:maria)

    assert_difference -> { PushSubscription.count }, 1 do
      post push_subscription_path, params: subscription_params, as: :json,
                                   headers: { "User-Agent" => "Mozilla/5.0 (Android) Chrome" }
    end

    assert_response :no_content
    subscription = PushSubscription.last
    assert_equal users(:maria), subscription.user
    assert_equal Current.session, subscription.session
    assert_equal [ "p256", "auth" ], [ subscription.p256dh_key, subscription.auth_key ]
    assert_equal "Mozilla/5.0 (Android) Chrome", subscription.user_agent
  end

  test "o mesmo navegador com outro login passa a assinatura para a conta nova" do
    subscription = create_push_subscription(users(:joao), endpoint: ENDPOINT)
    sign_in_as users(:maria)

    assert_no_difference -> { PushSubscription.count } do
      post push_subscription_path, params: subscription_params(keys: { p256dh: "chave-p256dh", auth: "chave-auth" }),
                                   as: :json
    end

    assert_equal users(:maria), subscription.reload.user
  end

  test "outro navegador não toma o endpoint de outra conta" do
    subscription = create_push_subscription(users(:joao), endpoint: ENDPOINT)
    sign_in_as users(:maria)

    post push_subscription_path, params: subscription_params, as: :json

    assert_response :unprocessable_content
    assert_equal users(:joao), subscription.reload.user
    assert_equal "chave-p256dh", subscription.p256dh_key
  end

  test "recusa endpoint fora dos serviços de push" do
    sign_in_as users(:maria)

    post push_subscription_path, params: subscription_params(endpoint: "https://example.com/coleta"), as: :json

    assert_response :unprocessable_content
    assert_equal 0, PushSubscription.count
  end

  test "desativa só a assinatura do próprio usuário" do
    other = create_push_subscription(users(:joao), endpoint: ENDPOINT)
    sign_in_as users(:maria)
    own = create_push_subscription(users(:maria), session: Current.session)

    delete push_subscription_path, params: { endpoint: ENDPOINT }, as: :json
    assert PushSubscription.exists?(other.id)

    delete push_subscription_path, params: { endpoint: own.endpoint }, as: :json
    assert_response :no_content
    assert_not PushSubscription.exists?(own.id)
  end

  test "a meta da chave pública só aparece com login" do
    get root_path
    assert_select "meta[name=push-public-key]", 0

    sign_in_as users(:maria)
    get root_path
    assert_select "meta[name=push-public-key][content=?][data-subscribed=false]", Vapid.public_key

    create_push_subscription(users(:maria), session: Current.session)
    get root_path
    assert_select "meta[name=push-public-key][data-subscribed=true]"
  end

  test "o perfil tem a seção de notificações neste aparelho" do
    sign_in_as users(:maria)

    get edit_profile_path

    assert_select "[data-controller=push-toggle]"
  end

  private
    def subscription_params(endpoint: ENDPOINT, keys: { p256dh: "p256", auth: "auth" })
      { subscription: { endpoint:, expirationTime: nil, keys: } }
    end
end
