require "application_system_test_case"

# Fluxo principal da etapa 1: postar → candidatar → ver candidato.
class JobFlowTest < ApplicationSystemTestCase
  test "um usuário publica a vaga, outro se candidata e o dono vê o candidato" do
    maria = users(:maria)
    joao = users(:joao)

    sign_in_as maria
    click_on "Publicar vaga"
    fill_in "Título", with: "Pintor de parede"
    fill_in "Descrição", with: "Pintar uma casa de dois quartos."
    select "Bico", from: "Tipo"
    select "Presencial", from: "Modalidade"
    click_on "Publicar"
    assert_text "Vaga publicada."
    assert_selector "h1", text: "Pintor de parede"
    sign_out

    sign_in_as joao
    click_on "Pintor de parede"
    assert_selector "h1", text: "Pintor de parede"
    click_on "Candidatar-se"
    assert_text "Candidatura enviada."
    assert_text "Você se candidatou"
    sign_out

    sign_in_as maria
    assert_text "1 candidatura"
    click_on "Pintor de parede"
    assert_selector "h1", text: "Pintor de parede"
    within ".card", text: "Candidatos" do
      assert_text "João Lima"
      assert_text "Pacoval"
    end
  end
end
