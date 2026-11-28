require "test_helper"

class IdentityTest < ActiveSupport::TestCase
  test "o mesmo uid do Google não vale para duas contas" do
    identity = Identity.new(user: users(:joao), provider: Identity::GOOGLE, uid: identities(:rita_google).uid)

    assert_not identity.valid?
    assert identity.errors[:uid].any?
  end

  test "uma conta tem no máximo um vínculo com o Google" do
    identity = Identity.new(user: users(:maria), provider: Identity::GOOGLE, uid: "outro-uid")

    assert_not identity.valid?
    assert identity.errors[:provider].any?
  end

  test "só aceita provedor conhecido e uid presente" do
    identity = Identity.new(user: users(:joao), provider: "facebook", uid: " ")

    assert_not identity.valid?
    assert identity.errors[:provider].any?
    assert identity.errors[:uid].any?
  end

  test "o banco barra uid repetido mesmo sem a validação" do
    assert_raises(ActiveRecord::RecordNotUnique) do
      Identity.insert!({ user_id: users(:joao).id, provider: Identity::GOOGLE, uid: identities(:rita_google).uid })
    end
  end
end
