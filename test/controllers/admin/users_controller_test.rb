require "test_helper"

class Admin::UsersControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:carla) }

  test "lista as contas com o estado de cada uma" do
    get admin_users_path

    assert_response :success
    assert_select ".admin-user", User.count
    assert_select ".admin-user", text: /Paulo Rocha.*Suspensa/m
    assert_select ".admin-user", text: /Carla Mendes.*Admin/m
  end

  test "busca por nome ou e-mail" do
    get admin_users_path, params: { q: "maria@" }

    assert_select ".admin-user", 1
    assert_select ".admin-user", /Maria Souza/
  end

  test "não oferece suspender admin" do
    get admin_users_path, params: { q: "carla" }

    assert_select "form[action='#{admin_user_suspension_path(users(:carla))}']", count: 0
  end
end
