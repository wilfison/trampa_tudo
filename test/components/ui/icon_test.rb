require "test_helper"

class Ui::IconTest < ComponentTestCase
  test "monta o ícone de contorno com aria-hidden" do
    assert_equal '<i class="bi bi-check" aria-hidden="true"></i>', ui.icon("check")
  end

  test "troca para o estilo preenchido" do
    assert_includes ui.icon("star", style: :fill), 'class="bi bi-star-fill"'
  end

  test "soma a classe e repassa os outros atributos" do
    html = ui.icon("eye", class: "me-1", title: "Ver")

    assert_includes html, 'class="bi bi-eye me-1"'
    assert_includes html, 'title="Ver"'
  end

  test "deixa o chamador trocar o aria-hidden" do
    assert_includes ui.icon("check", 'aria-hidden': false), 'aria-hidden="false"'
  end

  test "escapa o nome do ícone" do
    assert_includes ui.icon('x"><b'), "bi-x&quot;&gt;&lt;b"
  end

  test "recusa estilo desconhecido" do
    assert_raises(ArgumentError, match: /style inválido: :solid/) { ui.icon("check", style: :solid) }
  end
end
