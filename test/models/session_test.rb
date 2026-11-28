require "test_helper"

class SessionTest < ActiveSupport::TestCase
  setup { @session = users(:maria).sessions.create! }

  test "expired pega só a sessão sem uso há mais que LIFETIME" do
    assert_not_includes Session.expired, @session
    assert_includes Session.unexpired, @session

    @session.update_columns(updated_at: (Session::LIFETIME + 1.minute).ago)

    assert_includes Session.expired, @session
    assert_not_includes Session.unexpired, @session
  end

  test "resumable deixa de fora a sessão vencida e a de conta suspensa" do
    assert_includes Session.resumable, @session

    @session.user.update_columns(suspended_at: Time.current)
    assert_not_includes Session.resumable, @session

    @session.user.update_columns(suspended_at: nil)
    @session.update_columns(updated_at: (Session::LIFETIME + 1.minute).ago)
    assert_not_includes Session.resumable, @session
  end
end
