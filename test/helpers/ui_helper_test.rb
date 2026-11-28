require "test_helper"

class UiHelperTest < ActionView::TestCase
  test "devolve o construtor de componentes" do
    assert_kind_of Ui::Builder, ui
  end

  test "devolve o mesmo construtor durante a renderização" do
    assert_same ui, ui
  end

  test "expõe um método por componente" do
    assert_equal %i[alert avatar badge button card destroy_button destroy_modal dropdown flash_messages icon
                    page_header page_toolbar pagination section stat].sort,
                 Ui::Builder.public_instance_methods(false).sort
  end
end
