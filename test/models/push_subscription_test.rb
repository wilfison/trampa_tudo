require "test_helper"

class PushSubscriptionTest < ActiveSupport::TestCase
  test "aceita só endpoint https de um serviço de push de navegador" do
    user = users(:maria)
    session = user.sessions.create!
    valid = %w[ https://fcm.googleapis.com/fcm/send/abc https://updates.push.services.mozilla.com/wpush/v2/abc
                https://wns2-bn3p.notify.windows.com/w/?token=abc https://web.push.apple.com/abc ]
    invalid = %w[ http://fcm.googleapis.com/fcm/send/abc https://example.com/abc https://fcm.googleapis.com.example.com/abc
                  https://evilfcm.googleapis.com.evil/abc https://localhost/abc ]

    valid.each do |endpoint|
      assert PushSubscription.new(user:, session:, endpoint:, p256dh_key: "k", auth_key: "a").valid?, endpoint
    end
    invalid.each do |endpoint|
      assert_not PushSubscription.new(user:, session:, endpoint:, p256dh_key: "k", auth_key: "a").valid?, endpoint
    end
  end

  test "sair da conta apaga a assinatura do aparelho" do
    subscription = create_push_subscription(users(:maria))

    subscription.session.destroy!

    assert_not PushSubscription.exists?(subscription.id)
  end

  test "a sessão vencida apagada pela faxina diária leva a assinatura junto" do
    subscription = create_push_subscription(users(:maria))
    subscription.session.update_columns(updated_at: Session::LIFETIME.ago - 1.day)

    Session.expired.delete_all

    assert_not PushSubscription.exists?(subscription.id)
  end

  test "suspender a conta apaga as assinaturas" do
    create_push_subscription(users(:maria))

    users(:maria).suspend!

    assert_empty users(:maria).push_subscriptions
  end

  test "manda o aviso cifrado com as chaves VAPID e prazo de um dia" do
    subscription = create_push_subscription(users(:maria))

    with_push_sender do |sender|
      subscription.deliver(title: "Oi", body: "Corpo", path: "/vagas")

      delivery = sender.deliveries.sole
      assert_equal subscription.endpoint, delivery[:endpoint]
      assert_equal({ "title" => "Oi", "body" => "Corpo", "path" => "/vagas" }, JSON.parse(delivery[:message]))
      assert_equal Vapid.to_h, delivery[:vapid]
      assert_equal 1.day.to_i, delivery[:ttl]
    end
  end
end
