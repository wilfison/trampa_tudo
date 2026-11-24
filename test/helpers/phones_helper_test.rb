require "test_helper"

class PhonesHelperTest < ActionView::TestCase
  test "formata celular válido" do
    assert_equal "(93) 99123-4567", format_phone("+5593991234567")
  end

  test "devolve como está o que não é celular" do
    assert_nil format_phone(nil)
    assert_equal "+55123", format_phone("+55123")
  end
end
