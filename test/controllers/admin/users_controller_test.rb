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

  test "a paginação mantém a busca" do
    now = Time.current
    User.insert_all!(Array.new(21) do |i|
      { name: "Lote #{i}", email_address: "lote#{i}@example.com", password_digest: "x",
        locality_id: localities(:sede).id, created_at: now - i.minutes, updated_at: now }
    end)

    get admin_users_path(q: "lote")
    assert_select ".admin-user", 20
    assert_select "body", /21 contas/
    assert_select "nav.pagy-bootstrap li.next a[href=?]", "/admin/usuarios?q=lote&page=2"

    get admin_users_path(q: "lote", page: 2)
    assert_select ".admin-user", 1
  end
end
