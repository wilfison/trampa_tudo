require "test_helper"

class Admin::CategoriesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:carla) }

  test "lista as categorias na ordem, com as vagas de cada uma" do
    get admin_categories_path

    assert_response :success
    assert_equal [ "Construção", "Alimentação", "Outros" ], css_select(".admin-category > a").map(&:text)
    assert_select ".admin-category", text: /Construção/ do
      assert_select "a[href=?]", admin_job_postings_path(category: "construcao"), text: "2 vagas"
    end
  end

  test "só oferece remover categoria sem vaga" do
    empty = Category.create!(name: "Pesca", position: 5)

    get admin_categories_path

    assert_select "[data-form-action=?]", admin_category_path(empty)
    assert_select "[data-form-action=?]", admin_category_path(categories(:construcao)), count: 0
  end

  test "cria com o slug gerado do nome" do
    assert_difference -> { Category.count } do
      post admin_categories_path, params: { category: { name: "Saúde e cuidados", slug: "", position: 7 } }
    end

    assert_redirected_to admin_categories_path
    assert_equal "Categoria \"Saúde e cuidados\" criada.", flash[:notice]
    assert_equal "saude-e-cuidados", Category.find_by!(name: "Saúde e cuidados").slug
  end

  test "não cria com nome repetido" do
    assert_no_difference -> { Category.count } do
      post admin_categories_path, params: { category: { name: "construção", slug: "", position: 1 } }
    end

    assert_response :unprocessable_content
  end

  test "edita nome, slug e posição" do
    category = categories(:alimentacao)

    patch admin_category_path(category), params: { category: { name: "Comida", slug: "Comida", position: 2 } }

    assert_redirected_to admin_categories_path
    category.reload
    assert_equal [ "Comida", "comida", 2 ], [ category.name, category.slug, category.position ]
  end

  test "com slug inválido, o form volta e ainda aponta para a URL atual" do
    category = categories(:alimentacao)

    patch admin_category_path(category), params: { category: { name: "Alimentação", slug: "a b", position: 4 } }

    assert_response :unprocessable_content
    assert_select "form[action=?]", admin_category_path(category)
    assert_equal "alimentacao", category.reload.slug
  end

  test "remove categoria sem vaga" do
    empty = Category.create!(name: "Pesca", position: 5)

    assert_difference -> { Category.count }, -1 do
      delete admin_category_path(empty)
    end

    assert_redirected_to admin_categories_path
    assert_equal "Categoria \"Pesca\" removida.", flash[:notice]
  end

  test "não remove categoria com vaga" do
    assert_no_difference -> { Category.count } do
      delete admin_category_path(categories(:construcao))
    end

    assert_redirected_to admin_categories_path
    assert_equal "A categoria \"Construção\" tem vagas e não pode ser removida.", flash[:alert]
  end
end
