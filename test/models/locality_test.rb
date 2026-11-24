require "test_helper"

class LocalityTest < ActiveSupport::TestCase
  test "é válida com nome e município" do
    assert Locality.new(name: "Jutuarana", municipality: municipalities(:prainha)).valid?
  end

  test "exige nome e município" do
    locality = Locality.new

    assert_not locality.valid?
    assert_includes locality.errors[:name], "não pode ficar em branco"
    assert locality.errors[:municipality].any?
  end

  test "não repete nome no mesmo município" do
    assert_not Locality.new(name: "Pacoval", municipality: municipalities(:prainha)).valid?
    assert Locality.new(name: "Pacoval", municipality: municipalities(:santarem)).valid?
  end

  test "unicidade do nome ignora maiúsculas" do
    assert_not Locality.new(name: "pacoval", municipality: municipalities(:prainha)).valid?
  end

  test "nova localidade fica depois da sede por padrão" do
    locality = municipalities(:prainha).localities.create!(name: "Boa Vista")

    assert_equal 1, locality.position
    assert_equal localities(:sede), Locality.ordered.first
  end

  test "posição é inteiro não negativo" do
    assert_not Locality.new(name: "X", municipality: municipalities(:prainha), position: -1).valid?
    assert_not Locality.new(name: "X", municipality: municipalities(:prainha), position: 1.5).valid?
  end

  test "ordena pela posição" do
    assert_equal [ localities(:sede), localities(:pacoval) ], Locality.ordered.to_a
  end
end
