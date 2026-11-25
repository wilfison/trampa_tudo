require "test_helper"

class LegalControllerTest < ActionDispatch::IntegrationTest
  test "termos de uso são públicos" do
    get terms_path

    assert_response :success
    assert_select "h1", "Termos de uso"
    assert_select "a[href='#{privacy_path}']", minimum: 1
  end

  test "política de privacidade é pública" do
    get privacy_path

    assert_response :success
    assert_select "h1", "Política de privacidade"
    assert_select "a[href='#{terms_path}']", minimum: 1
  end

  test "o rodapé leva aos dois textos" do
    get root_path

    assert_select "footer a[href='#{terms_path}']"
    assert_select "footer a[href='#{privacy_path}']"
  end
end
