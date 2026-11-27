require "test_helper"
require "capybara/selenium/driver"
require "capybara/selenium/driver_specializations/chrome_driver"

# O Capybara 3.40 (última versão) limpa o navegador entre testes com
# Storage.clearDataForOrigin e origin "*", que o Chrome recente recusa
# ("* is not a valid URL"). Troca só essa chamada pela limpeza de cookies,
# que é o que o app guarda (sessão); tirar quando o Capybara corrigir.
module ChromeResetWithoutWildcardOrigin
  private
    def execute_cdp(cmd, params = {})
      return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

      super("Network.clearBrowserCookies")
    end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcardOrigin)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # Sem gerenciador de senhas: depois do login, o aviso de "senha vazada" do
  # Chrome (a das fixtures é "password") às vezes engole o clique seguinte.
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1000 ] do |options|
    options.add_preference("credentials_enable_service", false)
    options.add_preference("profile.password_manager_enabled", false)
    options.add_preference("profile.password_manager_leak_detection", false)
    options.add_argument("--disable-features=PasswordLeakDetection,PasswordManagerOnboarding")
  end

  # Login pelo formulário, como um usuário faria. A senha das fixtures é "password".
  def sign_in_as(user)
    visit new_session_path
    fill_in "E-mail", with: user.email_address
    fill_in "Senha", with: "password"
    click_on "Entrar", class: "w-100"
    assert_selector ".site-user-menu .avatar[aria-label='#{user.name}']"
  end

  def sign_out
    find(".site-user-menu .dropdown-toggle").click
    click_on "Sair"
    assert_link "Entrar"
  end
end
