require "application_system_test_case"

# Fluxo principal: postar → buscar e candidatar → ver o candidato com os botões de contato.
class JobFlowTest < ApplicationSystemTestCase
  test "um usuário publica a vaga, outro se candidata e o dono vê o candidato" do
    maria = users(:maria)
    joao = users(:joao)

    sign_in_as maria
    click_on "Publicar vaga"
    fill_in "Título", with: "Pintor de parede"
    fill_in "Descrição", with: "Pintar uma casa de dois quartos."
    select "Construção", from: "Categoria"
    select "Bico", from: "Tipo"
    select "Presencial", from: "Modalidade"
    click_button "Publicar"
    assert_text "Vaga publicada."
    assert_selector "h1", text: "Pintor de parede"
    sign_out

    sign_in_as joao
    fill_in "Cargo ou palavra-chave", with: "pintar casa"
    click_on "Buscar"
    assert_text "1 vaga encontrada"
    click_on "Pintor de parede"
    assert_selector "h1", text: "Pintor de parede"
    assert_text "o autor da vaga poderá ligar ou mandar WhatsApp"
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
      assert_button "Ligar"
      assert_button "WhatsApp"
    end
  end
end
