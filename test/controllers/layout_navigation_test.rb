require "test_helper"

class LayoutNavigationTest < ActionDispatch::IntegrationTest
  test "visitante vê os atalhos e o link de entrar na navegação inferior" do
    get root_path

    assert_select ".site-bottom-nav a.active[aria-current=page][href=?]", root_path
    assert_select ".site-bottom-nav a[href=?]", new_session_path
    assert_select ".site-bottom-nav a[href=?]", my_job_applications_path, count: 0
  end

  test "marca só a página atual" do
    get job_postings_path

    assert_select ".site-bottom-nav a.active", count: 1
    assert_select ".site-bottom-nav a.active[href=?]", job_postings_path
    assert_select ".site-header a.site-header-link.active[href=?]", job_postings_path
  end

  test "quem está logado vê as próprias listas no lugar do entrar" do
    sign_in_as users(:maria)
    get root_path

    assert_select ".site-bottom-nav a[href=?]", my_job_applications_path
    assert_select ".site-bottom-nav a[href=?]", my_job_postings_path
    assert_select ".site-bottom-nav a[href=?]", new_session_path, count: 0
  end
end
