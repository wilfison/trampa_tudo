require "test_helper"

class VapidTest < ActiveSupport::TestCase
  CREDENTIALS = ActiveSupport::OrderedOptions.new.merge!(
    vapid: { public_key: "publica-das-credentials", private_key: "privada-das-credentials", subject: "mailto:push@example.com" }
  )

  test "fora de production lê o ENV, mesmo com as chaves nas credentials" do
    with_credentials(CREDENTIALS) do
      assert_equal ENV["TT_VAPID_PUBLIC_KEY"], Vapid.public_key
      assert_equal ENV["TT_VAPID_PRIVATE_KEY"], Vapid.private_key
      assert Vapid.configured?
    end
  end

  test "em production as credentials vêm antes do ENV" do
    with_credentials(CREDENTIALS) do
      with_rails_env("production") do
        assert_equal "publica-das-credentials", Vapid.public_key
        assert_equal "privada-das-credentials", Vapid.private_key
        assert_equal "mailto:push@example.com", Vapid.subject
      end
    end
  end

  test "em production sem as chaves nas credentials cai no ENV" do
    with_credentials(ActiveSupport::OrderedOptions.new) do
      with_rails_env("production") { assert_equal ENV["TT_VAPID_PUBLIC_KEY"], Vapid.public_key }
    end
  end

  test "o contato padrão é o remetente dos e-mails" do
    assert_equal "mailto:#{Mail::Address.new(ActionMailer::Base.default[:from]).address}", Vapid.subject
  end

  test "sem as duas chaves o push fica desligado" do
    with_env("TT_VAPID_PRIVATE_KEY" => nil) { assert_not Vapid.configured? }
  end

  private
    # Sem stub no Minitest 6: um método só desta instância, removido no fim.
    def with_credentials(credentials)
      Rails.application.define_singleton_method(:credentials) { credentials }
      yield
    ensure
      Rails.application.singleton_class.remove_method(:credentials)
    end

    def with_rails_env(name)
      previous = Rails.env
      Rails.env = name
      yield
    ensure
      Rails.env = previous
    end

    def with_env(values)
      previous = values.keys.index_with { |key| ENV[key] }
      values.each { |key, value| ENV[key] = value }
      yield
    ensure
      previous.each { |key, value| ENV[key] = value }
    end
end
