require "application_system_test_case"

# Conta nova pelo Google (OmniAuth em modo de teste): conclui o cadastro, passa
# pelo gate do celular e publica a vaga.
class GoogleLoginTest < ApplicationSystemTestCase
  test "cria a conta com o Google, informa o celular e publica uma vaga" do
    mock_google(uid: "1000", email: "nova@gmail.com", name: "Nova Pessoa")

    visit new_registration_path
    click_on "Criar conta com Google"

    assert_selector "h1", text: "Concluir cadastro"
    assert_text "nova@gmail.com"
    select "Pacoval", from: "Localidade"
    check "user_terms_of_service"
    click_on "Criar conta", class: "w-100"
    assert_text "Conta criada. Olá, Nova Pessoa!"

    click_on "Publicar vaga"
    assert_text "Para publicar vagas e se candidatar, informe seu celular."
    fill_in "Celular", with: "(93) 99876-5432"
    click_on "Salvar"

    assert_selector "h1", text: "Publicar vaga"
    fill_in "Título", with: "Ajudante de pedreiro"
    fill_in "Descrição", with: "Ajudar na obra de uma casa."
    select "Construção", from: "Categoria"
    select "Diária", from: "Tipo"
    select "Presencial", from: "Modalidade"
    click_button "Publicar"
    assert_text "Vaga publicada."

    user = User.find_by!(email_address: "nova@gmail.com")
    assert_not user.password_set?
    assert_equal "1000", user.google_identity.uid
  end
end
