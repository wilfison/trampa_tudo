require "application_system_test_case"

class ColorModeTest < ApplicationSystemTestCase
  test "o modo escolhido vale nas outras páginas e volta ao do sistema" do
    visit root_path
    assert_selector "html[data-bs-theme='light']", visible: :all

    choose_color_mode "Escuro"
    assert_selector "html[data-bs-theme='dark']", visible: :all

    click_on "Vagas", match: :first
    assert_text "vagas encontradas"
    assert_selector "html[data-bs-theme='dark']", visible: :all

    visit root_path
    assert_selector "html[data-bs-theme='dark']", visible: :all

    # O Chrome headless segue o sistema em claro.
    choose_color_mode "Sistema"
    assert_selector "html[data-bs-theme='light']", visible: :all
    assert_nil page.evaluate_script("localStorage.getItem('color-mode')")
  end

  private
    def choose_color_mode(label)
      find(".site-color-mode > .btn").click
      within(".site-color-mode .dropdown-menu") { click_on label }
      # O menu fecha depois do clique: a opção marcada só se acha entre as ocultas.
      assert_selector ".site-color-mode [aria-pressed='true']", text: label, visible: :all
    end
end
