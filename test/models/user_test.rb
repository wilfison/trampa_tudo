require "test_helper"

class UserTest < ActiveSupport::TestCase
  def build_user(**attributes)
    User.new(name: "Ana", email_address: "ana@example.com", password: "segredo123",
             locality: localities(:sede), **attributes)
  end

  test "é válido com nome, e-mail, senha e localidade" do
    assert build_user.valid?
  end

  test "o cadastro exige o aceite dos termos e grava a data" do
    user = build_user

    assert_not user.valid?(:registration)
    assert_includes user.errors[:terms_of_service], "precisam ser aceitos para criar a conta"

    user.terms_of_service = "1"
    user.save!(context: :registration)
    assert_in_delta Time.current, user.terms_accepted_at, 5.seconds
  end

  test "fora do cadastro o aceite não é cobrado nem gravado" do
    user = build_user
    user.save!

    assert_nil user.terms_accepted_at
  end

  test "exige nome e localidade" do
    user = build_user(name: " ", locality: nil)

    assert_not user.valid?
    assert_includes user.errors[:name], "não pode ficar em branco"
    assert user.errors[:locality].any?
  end

  test "normaliza o e-mail e não repete" do
    user = build_user(email_address: " MARIA@Example.com ")

    assert_equal "maria@example.com", user.email_address
    assert_not user.valid?
    assert user.errors[:email_address].any?
  end

  test "celular é opcional" do
    assert build_user(phone: "").valid?
    assert_nil build_user(phone: " ").phone
  end

  test "normaliza o celular em E.164" do
    assert_equal "+5593991234567", build_user(phone: "(93) 99123-4567").phone
    assert_equal "+5593991234567", build_user(phone: "+55 93 99123-4567").phone
    assert_equal "+5593991234567", build_user(phone: "5593991234567").phone
  end

  test "aceita só celular brasileiro com DDD" do
    assert build_user(phone: "93991234567").valid?

    [ "9912345678", "9391234567", "0393991234567", "03991234567", "939912345678" ].each do |phone|
      user = build_user(phone: phone)

      assert_not user.valid?, "#{phone} não deveria ser válido"
      assert_includes user.errors[:phone], "precisa ser um celular com DDD, ex.: (93) 99999-9999"
    end
  end

  test "bio é opcional e curta" do
    assert_nil build_user(bio: "  ").bio
    assert build_user(bio: "a" * User::BIO_MAX_LENGTH).valid?
    assert_not build_user(bio: "a" * (User::BIO_MAX_LENGTH + 1)).valid?
  end

  test "senha tem no mínimo 8 caracteres" do
    assert_not build_user(password: "1234567").valid?
    assert build_user(password: "12345678").valid?
  end

  test "a conta nova exige senha" do
    user = build_user(password: nil)

    assert_not user.valid?
    assert_includes user.errors[:password], "não pode ficar em branco"
  end

  test "conta nova com o vínculo do Google pode nascer sem senha" do
    user = build_user(password: nil, email_address: "nova@gmail.com")
    user.identities.build(provider: Identity::GOOGLE, uid: "200")

    assert user.save
    assert_not user.password_set?
    assert_equal "200", user.google_identity.uid
    assert_not user.can_unlink_identity?
  end

  test "só conta com senha e com o Google vinculado pode desvincular" do
    assert users(:maria).can_unlink_identity?
    assert_nil users(:joao).google_identity
    assert_not users(:joao).can_unlink_identity?
  end

  test "conta nova com o digest pronto não precisa da senha em claro" do
    assert build_user(password: nil, password_digest: BCrypt::Password.create("segredo123")).valid?
  end

  test "excluir a conta apaga os vínculos" do
    assert_difference -> { Identity.count }, -1 do
      users(:rita).destroy!
    end
  end

  test "conta salva sem senha continua válida e não autentica" do
    user = users(:maria)
    user.update_columns(password_digest: nil)

    assert_not user.password_set?
    assert user.valid?
    assert_not user.authenticate("password")
    assert_nil User.authenticate_by(email_address: user.email_address, password: "password")
  end

  test "senha acima de 72 bytes e confirmação diferente são inválidas" do
    user = build_user(password: "á" * 37)

    assert_not user.valid?
    assert_includes user.errors[:password], "é longa demais"

    user = build_user(password: "segredo123", password_confirmation: "outra-senha")
    assert_not user.valid?
    assert user.errors[:password_confirmation].any?
  end

  test "não apaga a senha de quem já tem" do
    user = users(:maria)
    user.password = nil

    assert_not user.valid?
    assert_includes user.errors[:password], "não pode ficar em branco"
  end

  test "localidade com usuários não pode ser apagada" do
    assert_not localities(:sede).destroy
  end

  test "trocar o e-mail invalida o link de redefinição de senha já enviado" do
    user = users(:maria)
    token = user.password_reset_token
    assert_equal user, User.find_by_password_reset_token(token)

    user.update!(email_address: "maria.nova@example.com")

    assert_nil User.find_by_password_reset_token(token)
  end

  test "trocar a senha invalida o link de redefinição de senha" do
    user = users(:maria)
    token = user.password_reset_token

    user.update!(password: "outrasenha123")

    assert_nil User.find_by_password_reset_token(token)
  end

  test "perfil completo exige e-mail confirmado e celular" do
    assert users(:maria).profile_complete?
    assert_not users(:lucas).profile_complete?

    users(:lucas).email_verified_at = Time.current
    assert_not users(:lucas).profile_complete?
  end

  test "suspender marca a conta e encerra as sessões" do
    user = users(:maria)
    user.sessions.create!

    user.suspend!

    assert user.reload.suspended?
    assert_empty user.sessions
    assert_not_includes User.active, user
  end

  test "reativar desfaz a suspensão" do
    user = users(:paulo)

    user.reactivate!

    assert_not user.reload.suspended?
    assert_includes User.active, user
  end

  test "search busca por nome ou e-mail, sem tratar % como curinga" do
    assert_equal [ users(:maria) ], User.search("souza").to_a
    assert_equal [ users(:ana) ], User.search("ANA.COSTA@").to_a
    assert_empty User.search("%")
  end
end
