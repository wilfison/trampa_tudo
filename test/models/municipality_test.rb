require "test_helper"

class MunicipalityTest < ActiveSupport::TestCase
  test "é válido com nome e UF" do
    assert Municipality.new(name: "Almeirim", state: "PA").valid?
  end

  test "exige nome e UF" do
    municipality = Municipality.new

    assert_not municipality.valid?
    assert_includes municipality.errors[:name], "não pode ficar em branco"
    assert_includes municipality.errors[:state], "não pode ficar em branco"
  end

  test "normaliza a UF para maiúsculas" do
    assert_equal "PA", Municipality.new(state: " pa ").state
  end

  test "rejeita UF que não tem duas letras" do
    assert_not Municipality.new(name: "Almeirim", state: "PAR").valid?
    assert_not Municipality.new(name: "Almeirim", state: "P1").valid?
  end

  test "não repete nome na mesma UF" do
    assert_not Municipality.new(name: "Prainha", state: "PA").valid?
    assert Municipality.new(name: "Prainha", state: "AM").valid?
  end

  test "unicidade do nome ignora maiúsculas" do
    assert_not Municipality.new(name: "prainha", state: "pa").valid?
  end

  test "lista as localidades pela posição" do
    assert_equal [ localities(:sede), localities(:pacoval) ], municipalities(:prainha).localities.to_a
  end

  test "não apaga município com localidades" do
    municipality = municipalities(:prainha)

    assert_not municipality.destroy
    assert municipality.errors[:base].any?
    assert Municipality.exists?(municipality.id)
  end
end
