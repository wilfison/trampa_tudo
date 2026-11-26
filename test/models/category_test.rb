require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "gera o slug a partir do nome, sem acento" do
    category = Category.create!(name: "  Saúde   e cuidados ")

    assert_equal "Saúde e cuidados", category.name
    assert_equal "saude-e-cuidados", category.slug
    assert_equal "saude-e-cuidados", category.to_param
  end

  test "mantém o slug informado" do
    assert_equal "obras", Category.create!(name: "Obras civis", slug: "obras").slug
  end

  test "nome e slug são únicos" do
    category = Category.new(name: "construção", slug: "construcao")

    assert_not category.valid?
    assert category.errors[:name].any?
    assert category.errors[:slug].any?
  end

  test "o banco também barra nome repetido com outra caixa" do
    assert_raises(ActiveRecord::RecordNotUnique) do
      Category.new(name: "OUTROS", slug: "outros-2").save!(validate: false)
    end
  end

  test "slug só com minúsculas, números e hífen" do
    [ "Com Espaço", "acentuação", "-borda", "duplo--hifen" ].each do |slug|
      assert_not Category.new(name: "X", slug:).valid?, slug
    end
  end

  test "slug vai para minúsculas, sem espaço nas pontas" do
    category = Category.new(name: "Pesca", slug: " Pesca ")

    assert category.valid?
    assert_equal "pesca", category.slug
  end

  test "a busca pelo slug não normaliza: URL com maiúscula não acha" do
    assert_nil Category.find_by(slug: "CONSTRUCAO")
  end

  test "slug gerado que passa do limite é cortado" do
    category = Category.new(name: "Æ" * 30)

    assert category.valid?
    assert_operator category.slug.length, :<=, Category::NAME_MAX_LENGTH
    assert_not category.slug.end_with?("-")
  end

  test "to_param usa o slug gravado enquanto o novo não é salvo" do
    category = categories(:alimentacao)
    category.slug = "comida"

    assert_equal "alimentacao", category.to_param
    assert_equal "comida", Category.new(slug: "comida").to_param
  end

  test "ordena pela posição e depois pelo nome" do
    assert_equal %w[ construcao alimentacao outros ], Category.ordered.pluck(:slug)
  end

  test "não apaga categoria com vagas" do
    assert_not categories(:construcao).destroy
    assert categories(:construcao).errors[:base].any?
  end
end
