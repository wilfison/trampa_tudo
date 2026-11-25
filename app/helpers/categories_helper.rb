module CategoriesHelper
  # O erro do belongs_to fica em :category, então a classe is-invalid vem daqui
  # (mesmo motivo do locality_select).
  def category_select(form, attribute = :category_id, **html_options)
    invalid = form.object&.errors&.include?(attribute.to_s.delete_suffix("_id").to_sym)
    classes = token_list("form-select", html_options.delete(:class), "is-invalid": invalid)
    form.collection_select attribute, Category.ordered, :id, :name,
                           { prompt: "Selecione a categoria" }, { class: classes, required: true, **html_options }
  end
end
