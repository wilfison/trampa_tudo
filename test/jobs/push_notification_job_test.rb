require "test_helper"

class PushNotificationJobTest < ActiveJob::TestCase
  setup do
    @job_application = job_applications(:ana_pedreiro)
  end

  test "manda o aviso a cada aparelho do destinatário" do
    phone = create_push_subscription(users(:maria))
    laptop = create_push_subscription(users(:maria))
    create_push_subscription(users(:ana))

    with_push_sender do |sender|
      PushNotificationJob.perform_now("Notification::NewApplication", @job_application)

      assert_equal [ phone.endpoint, laptop.endpoint ].sort, sender.deliveries.pluck(:endpoint).sort
      message = JSON.parse(sender.deliveries.first[:message])
      assert_equal "Nova candidatura", message["title"]
      assert_equal "Ana Costa se candidatou a Ajudante de pedreiro", message["body"]
      assert_equal "/vagas/#{@job_application.job_posting.to_param}", message["path"]
    end
  end

  test "apaga a assinatura expirada, inválida ou de outra chave VAPID e segue para as outras" do
    expired = create_push_subscription(users(:maria))
    invalid = create_push_subscription(users(:maria))
    other_key = create_push_subscription(users(:maria))
    broken = create_push_subscription(users(:maria))
    working = create_push_subscription(users(:maria))
    errors = {
      expired.endpoint => push_response_error(WebPush::ExpiredSubscription, 410),
      invalid.endpoint => push_response_error(WebPush::InvalidSubscription, 404),
      other_key.endpoint => push_response_error(WebPush::Unauthorized, 403),
      broken.endpoint => push_response_error(WebPush::PushServiceError, 503)
    }

    with_push_sender(PushTestHelper::FakeSender.new(error: errors.method(:[]))) do |sender|
      PushNotificationJob.perform_now("Notification::NewApplication", @job_application)

      assert_equal [ working.endpoint ], sender.deliveries.pluck(:endpoint)
    end
    assert_equal [ broken, working ].map(&:id).sort, users(:maria).push_subscriptions.ids.sort
  end

  test "não manda o aviso que deixou de valer nem para conta suspensa" do
    create_push_subscription(users(:maria))
    job_posting = job_postings(:pedreiro)

    with_push_sender do |sender|
      PushNotificationJob.perform_now("Notification::DeadlineApproaching", job_posting)
      job_posting.close_by_admin!(reason: "spam")
      PushNotificationJob.perform_now("Notification::NewApplication", @job_application)

      assert_empty sender.deliveries
    end
  end

  test "não manda nada sem as chaves VAPID" do
    create_push_subscription(users(:maria))
    private_key = ENV.delete("TT_VAPID_PRIVATE_KEY")

    with_push_sender do |sender|
      PushNotificationJob.perform_now("Notification::NewApplication", @job_application)

      assert_empty sender.deliveries
    end
  ensure
    ENV["TT_VAPID_PRIVATE_KEY"] = private_key
  end

  test "recusa classe que não é Notification" do
    assert_raises(ArgumentError) { PushNotificationJob.perform_now("User", @job_application) }
  end
end
