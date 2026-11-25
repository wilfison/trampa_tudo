require "test_helper"

class Admin::SuspensionsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:carla) }

  test "suspende a conta e encerra as sessões dela" do
    user = users(:maria)
    user.sessions.create!

    post admin_user_suspension_path(user)

    assert_redirected_to admin_users_path
    assert_response :see_other
    assert_equal "Conta de Maria Souza suspensa.", flash[:notice]
    assert user.reload.suspended?
    assert_empty user.sessions
  end

  test "volta para a busca de onde veio" do
    referer = admin_users_url(q: "maria")

    post admin_user_suspension_path(users(:maria)), headers: { "HTTP_REFERER" => referer }

    assert_redirected_to referer
  end

  test "não suspende admin" do
    other_admin = users(:maria)
    other_admin.update_columns(admin: true)

    post admin_user_suspension_path(other_admin)

    assert_equal "Não é possível suspender um admin.", flash[:alert]
    assert_not other_admin.reload.suspended?
  end

  test "reativa a conta" do
    delete admin_user_suspension_path(users(:paulo))

    assert_redirected_to admin_users_path
    assert_equal "Conta de Paulo Rocha reativada.", flash[:notice]
    assert_not users(:paulo).reload.suspended?
  end
end
