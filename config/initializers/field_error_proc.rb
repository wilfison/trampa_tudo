# Campo com erro de validação ganha a classe `is-invalid` do Bootstrap, em vez
# do <div class="field_with_errors"> padrão do Rails, que quebra o layout dos
# formulários. O label fica como está.
ActiveSupport.on_load(:action_view) do
  ActionView::Base.field_error_proc = proc do |html_tag, _instance|
    fragment = Nokogiri::HTML5::DocumentFragment.parse(html_tag)
    field = fragment.at_css("input, select, textarea")

    if field
      field.add_class("is-invalid")
      fragment.to_html.html_safe # rubocop:disable Rails/OutputSafety
    else
      html_tag
    end
  end
end
