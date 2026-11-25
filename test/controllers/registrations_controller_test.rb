require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "new" do
    get new_registration_path

    assert_response :success
    assert_select "select[name='user[locality_id]'] option", text: "Prainha (Sede)"
  end

  test "cria a conta, já entra e pede a confirmação do e-mail" do
    assert_difference -> { User.count } do
      assert_enqueued_emails 1 do
        post registration_path, params: { user: {
          name: "Ana Paula", email_address: "ana@example.com", password: "segredo123",
          password_confirmation: "segredo123", phone: "(93) 99876-5432", locality_id: localities(:pacoval).id
        } }
      end
    end

    user = User.last
    assert_equal "+5593998765432", user.phone
    assert_equal localities(:pacoval), user.locality
    assert_not user.email_verified?
    assert_redirected_to email_verification_path
    assert cookies[:session_id].present?
  end

  test "com dados inválidos mostra os erros" do
    assert_no_difference -> { User.count } do
      post registration_path, params: { user: {
        name: "", email_address: "maria@example.com", password: "a", password_confirmation: "b", locality_id: ""
      } }
    end

    assert_response :unprocessable_content
    assert_select ".alert-danger li", minimum: 3
    assert_select "input.is-invalid[name='user[name]']"
    assert_select "select.is-invalid[name='user[locality_id]']"
  end

  test "celular inválido volta como foi digitado" do
    post registration_path, params: { user: {
      name: "Ana", email_address: "ana@example.com", password: "segredo123", password_confirmation: "segredo123",
      phone: "9123-4567", locality_id: localities(:sede).id
    } }

    assert_response :unprocessable_content
    assert_select "input.is-invalid[name='user[phone]'][value='9123-4567']"
  end

  test "e-mail repetido por corrida no banco vira erro de validação" do
    params = { user: {
      name: "Ana", email_address: "ana@example.com", password: "segredo123", password_confirmation: "segredo123",
      locality_id: localities(:sede).id
    } }

    # Simula o outro cadastro ganhando a corrida: a validação passa e o INSERT
    # bate no índice único.
    with_save_raising_not_unique { post registration_path, params: params }

    assert_response :unprocessable_content
    assert_select ".alert-danger", /E-mail já está em uso/
  end

  test "quem já está logado vai para a home" do
    sign_in_as users(:maria)

    get new_registration_path

    assert_redirected_to root_path
  end

  test "limita o cadastro a 10 tentativas em 3 minutos" do
    with_rate_limit_counting do
      11.times { post registration_path, params: { user: { name: "" } } }
    end

    assert_redirected_to new_registration_path
    assert_equal "Muitas tentativas. Tente de novo daqui a pouco.", flash[:alert]
  end

  private
    # Minitest 6 não traz mais o stub; redefine User.new só durante o bloco.
    def with_save_raising_not_unique
      original_new = User.method(:new)
      User.define_singleton_method(:new) do |*args, **kwargs, &block|
        original_new.call(*args, **kwargs, &block).tap do |user|
          user.define_singleton_method(:save) { |*| raise ActiveRecord::RecordNotUnique, "duplicate key" }
        end
      end
      yield
    ensure
      User.singleton_class.remove_method(:new)
    end
end
