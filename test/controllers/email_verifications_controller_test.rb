require "test_helper"

class EmailVerificationsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup { @user = users(:lucas) }

  test "exige login" do
    get email_verification_path

    assert_redirected_to new_session_path
  end

  test "show pede o código" do
    sign_in_as @user

    get email_verification_path

    assert_response :success
    assert_select "input[name='code'][autocomplete='one-time-code']"
    assert_select ".site-complete-profile", count: 0
  end

  test "quem já confirmou vai para a home" do
    sign_in_as users(:maria)

    get email_verification_path

    assert_redirected_to root_path
  end

  test "o código certo confirma o e-mail" do
    sign_in_as @user
    code = @user.generate_email_verification_code!

    post email_verification_path, params: { code: code }

    assert_redirected_to root_url
    assert @user.reload.email_verified?
  end

  test "o código errado mostra as tentativas restantes" do
    sign_in_as @user
    @user.generate_email_verification_code!

    post email_verification_path, params: { code: "abcdef" }

    assert_response :unprocessable_content
    assert_select ".alert-danger", /Restam 4 tentativas/
    assert_not @user.reload.email_verified?
  end

  test "código vencido pede um novo" do
    sign_in_as @user
    code = @user.generate_email_verification_code!

    travel 16.minutes do
      post email_verification_path, params: { code: code }
    end

    assert_response :unprocessable_content
    assert_select ".alert-danger", /venceu/
  end

  test "reenviar manda um código novo" do
    sign_in_as @user

    assert_enqueued_email_with EmailVerificationMailer, :code, args: [ @user ] do
      post resend_email_verification_path
    end
    assert_redirected_to email_verification_path
  end

  test "o código não vai para o log" do
    sign_in_as @user

    post email_verification_path, params: { code: "123456" }

    assert_equal "[FILTERED]", request.filtered_parameters["code"]
  end

  test "errar o código não gasta o limite do reenvio" do
    sign_in_as @user
    @user.generate_email_verification_code!

    with_rate_limit_counting do
      4.times { post email_verification_path, params: { code: "000000" } }
      post resend_email_verification_path
    end

    assert_equal "Enviamos um código novo para #{@user.email_address}.", flash[:notice]
  end

  test "limita o reenvio a 3 em 15 minutos" do
    sign_in_as @user

    with_rate_limit_counting do
      4.times { post resend_email_verification_path }
    end

    assert_redirected_to email_verification_path
    assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
  end

  test "limita a conferência do código a 10 em 3 minutos" do
    sign_in_as @user

    with_rate_limit_counting do
      11.times { post email_verification_path, params: { code: "000000" } }
    end

    assert_redirected_to email_verification_path
    assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
  end

  test "o alerta aparece para quem não confirmou" do
    sign_in_as @user

    get root_path

    assert_select ".site-complete-profile a[href='#{email_verification_path}']"
  end

  test "o alerta não aparece para quem confirmou" do
    sign_in_as users(:maria)

    get root_path

    assert_select ".site-complete-profile", count: 0
  end
end
