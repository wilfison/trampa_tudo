module PhonesHelper
  # "+5593991234567" → "(93) 99123-4567". Número fora do formato de celular
  # (ex.: inválido, de volta no formulário) sai como está.
  def format_phone(phone)
    return phone unless phone&.match?(User::MOBILE_PHONE_FORMAT)

    phone.sub(/\A\+55(\d{2})(\d{5})(\d{4})\z/, '(\1) \2-\3')
  end

  # Valor do campo de celular: o número formatado ou, se ele não passou na
  # validação, o texto que a pessoa digitou (sem o +55 que o normalizes põe).
  def phone_field_value(user)
    user.errors.include?(:phone) ? user.phone_before_type_cast : format_phone(user.phone)
  end
end
