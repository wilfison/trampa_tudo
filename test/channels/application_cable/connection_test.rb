require "test_helper"

class ApplicationCable::ConnectionTest < ActionCable::Connection::TestCase
  test "conecta com a sessão de uma conta ativa" do
    session = users(:maria).sessions.create!
    cookies.signed[:session_id] = session.id

    connect

    assert_equal users(:maria), connection.current_user
  end

  test "recusa a sessão de uma conta suspensa" do
    session = users(:paulo).sessions.create!
    cookies.signed[:session_id] = session.id

    assert_reject_connection { connect }
  end
end
