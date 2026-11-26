require "test_helper"

class Admin::AccessTest < ActionDispatch::IntegrationTest
  test "visitante recebe 404" do
    get admin_root_path
    assert_response :not_found

    get admin_job_postings_path
    assert_response :not_found
  end

  test "quem não é admin recebe 404" do
    sign_in_as users(:maria)

    get admin_users_path
    assert_response :not_found

    assert_no_difference -> { JobPosting.count } do
      delete admin_job_posting_path(job_postings(:cozinheira))
    end
    assert_response :not_found

    post admin_job_posting_closure_path(job_postings(:cozinheira))
    assert_response :not_found
    assert_not job_postings(:cozinheira).reload.closed?

    get admin_categories_path
    assert_response :not_found

    assert_no_difference -> { Category.count } do
      post admin_categories_path, params: { category: { name: "Pesca", position: 5 } }
    end
    assert_response :not_found

    get admin_reports_path
    assert_response :not_found

    post admin_job_posting_report_review_path(job_postings(:pedreiro), outcome: "resolved")
    assert_response :not_found
    assert reports(:golpe_pedreiro).reload.pending?

    post admin_user_suspension_path(users(:joao))
    assert_response :not_found
    assert_not users(:joao).reload.suspended?
  end

  test "o menu mostra o admin só para admin" do
    sign_in_as users(:maria)
    get root_path
    assert_select "a[href='#{admin_root_path}']", count: 0

    sign_in_as users(:carla)
    get root_path
    assert_select "a[href='#{admin_root_path}']"
  end

  test "a raiz do admin mostra as vagas" do
    sign_in_as users(:carla)

    get admin_root_path

    assert_response :success
    assert_select ".nav-link.active", "Vagas"
  end
end
