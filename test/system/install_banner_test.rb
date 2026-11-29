require "application_system_test_case"

# A faixa decide pelo user agent (só celular), então cada caso tem o próprio navegador emulado.
# Cada driver precisa de nome próprio (`options: { name: }`): o Capybara guarda a sessão pelo
# nome, e com o mesmo :selenium as classes dividiriam o navegador da primeira.
module InstallBannerTestHelper
  ANDROID = "Mozilla/5.0 (Linux; Android 14; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) " \
            "Chrome/130.0.0.0 Mobile Safari/537.36".freeze
  IPHONE = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 " \
           "(KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1".freeze
  IPHONE_INSTAGRAM = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 " \
                     "(KHTML, like Gecko) Mobile/15E148 Instagram 350.0.0.0.0".freeze

  def self.included(base)
    # O reset do navegador entre testes só limpa cookies (ver ApplicationSystemTestCase), e a
    # dispensa da faixa fica no localStorage.
    base.setup do
      visit root_path
      page.execute_script("localStorage.removeItem('install-banner-dismissed-at')")
      visit root_path
    end
  end

  def self.phone(user_agent)
    proc do |options|
      options.add_emulation(user_agent: user_agent,
                            device_metrics: { width: 390, height: 844, pixelRatio: 2, touch: true })
    end
  end

  private
    # Em px; 60 é a navegação inferior ($bottom-nav-height).
    def body_padding_bottom
      page.evaluate_script("parseFloat(getComputedStyle(document.body).paddingBottom)")
    end

    # O Chrome às vezes oferece instalar sozinho (com o service worker já registrado), mas não
    # dá para contar com isso nem abrir o prompt de verdade: o evento simulado toma o lugar.
    # `outcome` é a escolha no prompt nativo: "accepted" (instalou) ou "dismissed" (recusou).
    def offer_install(outcome: "accepted")
      page.execute_script(<<~JS, outcome)
        const event = new Event("beforeinstallprompt", { cancelable: true })
        event.prompt = () => { window.installPrompted = true }
        event.userChoice = Promise.resolve({ outcome: arguments[0] })
        window.dispatchEvent(event)
      JS
    end
end

class InstallBannerAndroidTest < ApplicationSystemTestCase
  include InstallBannerTestHelper
  driven_by :selenium, using: :headless_chrome, options: { name: :android_chrome },
                       &InstallBannerTestHelper.phone(InstallBannerTestHelper::ANDROID)

  test "aparece quando o navegador oferece instalar e some por um tempo ao dispensar" do
    offer_install
    within(".site-install-banner") { click_on "Instalar" }
    assert_selector ".site-install-banner", visible: :hidden
    assert page.evaluate_script("window.installPrompted")

    offer_install
    find(".site-install-banner .btn-close").click
    assert_selector ".site-install-banner", visible: :hidden

    visit job_postings_path
    offer_install
    assert_selector ".site-install-banner", visible: :hidden
  end

  test "recusar o prompt nativo vale como dispensar a faixa" do
    offer_install(outcome: "dismissed")
    within(".site-install-banner") { click_on "Instalar" }
    assert_selector ".site-install-banner", visible: :hidden

    visit job_postings_path
    offer_install
    assert_selector ".site-install-banner", visible: :hidden
  end

  test "some quando o app é instalado pelo menu do navegador" do
    offer_install
    assert_selector ".site-install-banner", text: "Instale o Trampa Tudo"

    page.execute_script("window.dispatchEvent(new Event('appinstalled'))")
    assert_selector ".site-install-banner", visible: :hidden
  end

  test "reserva espaço no fim da página enquanto aparece" do
    offer_install
    assert_selector ".site-install-banner", text: "Instale o Trampa Tudo"
    banner = page.evaluate_script("document.querySelector('.site-install-banner').offsetHeight")
    assert_operator body_padding_bottom, :>=, banner + 60, "a faixa cobriria o rodapé"

    find(".site-install-banner .btn-close").click
    assert_equal 60, body_padding_bottom
  end

  test "continua visível ao navegar pelo Turbo" do
    offer_install

    click_on "Vagas", match: :first
    assert_text "vagas encontradas"
    assert_selector ".site-install-banner", text: "Instale o Trampa Tudo"
  end
end

class InstallBannerIphoneTest < ApplicationSystemTestCase
  include InstallBannerTestHelper
  driven_by :selenium, using: :headless_chrome, options: { name: :iphone_chrome },
                       &InstallBannerTestHelper.phone(InstallBannerTestHelper::IPHONE)

  test "mostra como instalar pelo menu Compartilhar" do
    assert_selector ".site-install-banner", text: "Adicionar à Tela de Início"
    assert_no_button "Instalar"
  end
end

class InstallBannerIphoneInAppTest < ApplicationSystemTestCase
  include InstallBannerTestHelper
  driven_by :selenium, using: :headless_chrome, options: { name: :iphone_instagram_chrome },
                       &InstallBannerTestHelper.phone(InstallBannerTestHelper::IPHONE_INSTAGRAM)

  test "não aparece no navegador embutido de app, que não instala" do
    assert_selector ".site-install-banner", visible: :hidden
  end
end

class InstallBannerDesktopTest < ApplicationSystemTestCase
  include InstallBannerTestHelper

  test "não aparece no desktop, nem quando o navegador oferece instalar" do
    offer_install
    assert_selector ".site-install-banner", visible: :hidden
  end
end
