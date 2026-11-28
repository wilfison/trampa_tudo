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
        post registration_path, params: { subtitle: "", user: {
          name: "Ana Paula", email_address: "ana@example.com", password: "segredo123",
          password_confirmation: "segredo123", phone: "(93) 99876-5432", locality_id: localities(:pacoval).id,
          terms_of_service: "1"
        } }
      end
    end

    user = User.last
    assert_equal "+5593998765432", user.phone
    assert_equal localities(:pacoval), user.locality
    assert_not user.email_verified?
    assert_in_delta Time.current, user.terms_accepted_at, 5.seconds
    assert_redirected_to email_verification_path
    assert cookies[:session_id].present?
  end

  test "new traz o campo-isca escondido, sem estilo inline" do
    get new_registration_path

    assert_select "form .d-none input[name=subtitle][tabindex='-1']"
    assert_select "form style", count: 0
  end

  test "campo-isca preenchido não cria a conta e devolve o formulário preenchido" do
    assert_no_difference -> { User.count } do
      assert_no_enqueued_emails do
        post registration_path, params: { subtitle: "comprar agora", user: {
          name: "Ana Paula", email_address: "ana@example.com", password: "segredo123",
          password_confirmation: "segredo123", locality_id: localities(:pacoval).id, terms_of_service: "1"
        } }
      end
    end

    assert_response :unprocessable_content
    assert_equal "Não foi possível criar a conta. Tente de novo.", flash[:alert]
    assert_select "input[name='user[name]'][value='Ana Paula']"
    assert_select "input[name='user[email_address]'][value='ana@example.com']"
    assert cookies[:session_id].blank?
  end

  test "new mostra o aceite dos termos com links para os textos" do
    get new_registration_path

    assert_select "input[type=checkbox][name='user[terms_of_service]'][required]"
    assert_select "label[for=user_terms_of_service] a[href='#{terms_path}'][target=_blank]"
    assert_select "label[for=user_terms_of_service] a[href='#{privacy_path}'][target=_blank]"
  end

  test "sem aceitar os termos não cria a conta" do
    params = { name: "Ana", email_address: "ana@example.com", password: "segredo123",
               password_confirmation: "segredo123", locality_id: localities(:sede).id }

    # "0" é o que o checkbox desmarcado envia; sem a chave, é um pedido forjado.
    [ params.merge(terms_of_service: "0"), params ].each do |user_params|
      assert_no_difference -> { User.count } do
        post registration_path, params: { user: user_params }
      end

      assert_response :unprocessable_content
      assert_select ".alert-danger", /Termos de uso e política de privacidade precisam ser aceitos/
      assert_select "input.is-invalid[type=checkbox][name='user[terms_of_service]']"
    end
  end

  test "sem senha não cria a conta" do
    assert_no_difference -> { User.count } do
      post registration_path, params: { user: {
        name: "Ana Paula", email_address: "ana@example.com", password: "", password_confirmation: "",
        locality_id: localities(:sede).id, terms_of_service: "1"
      } }
    end

    assert_response :unprocessable_content
    assert_select "input.is-invalid[name='user[password]']"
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
      locality_id: localities(:sede).id, terms_of_service: "1"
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
