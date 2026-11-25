require "test_helper"

class User::EmailVerificationTest < ActiveSupport::TestCase
  setup { @user = users(:lucas) }

  test "o código certo confirma o e-mail e limpa o código" do
    code = @user.generate_email_verification_code!

    assert_match(/\A\d{6}\z/, code)
    assert_equal :verified, @user.verify_email_code(code)
    @user.reload
    assert @user.email_verified?
    assert_nil @user.email_verification_code_digest
    assert_equal :missing, @user.verify_email_code(code)
  end

  test "aceita o código com espaço ou traço" do
    code = @user.generate_email_verification_code!

    assert_equal :verified, @user.verify_email_code(" #{code[0, 3]}-#{code[3, 3]} ")
  end

  test "guarda só o digest" do
    code = @user.generate_email_verification_code!

    assert_not_equal code, @user.reload.email_verification_code_digest
    assert_not_includes @user.email_verification_code_digest, code
  end

  test "código errado conta tentativa" do
    @user.generate_email_verification_code!

    assert_equal :invalid, @user.verify_email_code("000000x")
    assert_equal 1, @user.reload.email_verification_attempts
    assert_equal User::EmailVerification::CODE_MAX_ATTEMPTS - 1, @user.email_verification_attempts_left
    assert_not @user.email_verified?
  end

  test "depois das tentativas esgotadas nem o código certo vale" do
    code = @user.generate_email_verification_code!
    wrong = code == "111111" ? "222222" : "111111"

    User::EmailVerification::CODE_MAX_ATTEMPTS.times { assert_equal :invalid, @user.verify_email_code(wrong) }

    assert_equal :too_many_attempts, @user.verify_email_code(code)
    assert_not @user.reload.email_verified?
  end

  test "o limite de tentativas vale mesmo com o objeto desatualizado" do
    @user.generate_email_verification_code!
    User.where(id: @user.id).update_all(email_verification_attempts: User::EmailVerification::CODE_MAX_ATTEMPTS)

    assert_equal :too_many_attempts, @user.verify_email_code("123456")
  end

  test "o código vence" do
    code = @user.generate_email_verification_code!

    travel User::EmailVerification::CODE_EXPIRES_IN + 1.second do
      assert_equal :expired, @user.verify_email_code(code)
    end
    assert_not @user.reload.email_verified?
  end

  test "um código novo invalida o anterior e zera as tentativas" do
    old_code = @user.generate_email_verification_code!
    @user.verify_email_code("abc")
    new_code = @user.generate_email_verification_code!
    skip "códigos iguais por acaso" if old_code == new_code

    assert_equal 0, @user.email_verification_attempts
    assert_equal :invalid, @user.verify_email_code(old_code)
    assert_equal :verified, @user.verify_email_code(new_code)
  end

  test "trocar o e-mail desfaz a verificação" do
    user = users(:maria)
    assert user.email_verified?

    user.update!(email_address: "maria.nova@example.com")

    assert_not user.reload.email_verified?
  end

  test "salvar sem trocar o e-mail mantém a verificação" do
    user = users(:maria)

    user.update!(name: "Maria S.")

    assert user.reload.email_verified?
  end
end
