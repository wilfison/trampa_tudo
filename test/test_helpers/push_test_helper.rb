# Assinaturas push e um envio falso no lugar do WebPush: nada sai para um
# serviço de push de verdade.
module PushTestHelper
  # Grava cada payload_send; com error:, levanta o erro (pode ser um bloco que recebe o endpoint).
  class FakeSender
    attr_reader :deliveries

    def initialize(error: nil)
      @error = error
      @deliveries = []
    end

    def payload_send(**options)
      error = @error.respond_to?(:call) ? @error.call(options[:endpoint]) : @error
      raise error if error

      @deliveries << options
    end
  end

  def with_push_sender(sender = FakeSender.new)
    previous = PushSubscription.sender
    PushSubscription.sender = sender
    yield sender
  ensure
    PushSubscription.sender = previous
  end

  def create_push_subscription(user, session: user.sessions.create!,
                               endpoint: "https://fcm.googleapis.com/fcm/send/#{SecureRandom.hex(8)}")
    PushSubscription.create!(user:, session:, endpoint:, p256dh_key: "chave-p256dh", auth_key: "chave-auth")
  end

  def push_response_error(error_class, status)
    response = Net::HTTPResponse::CODE_TO_OBJ.fetch(status.to_s).new("1.1", status.to_s, "erro")
    response.instance_variable_set(:@read, true)
    error_class.new(response, "fcm.googleapis.com")
  end
end

ActiveSupport.on_load(:active_support_test_case) do
  include PushTestHelper
end
