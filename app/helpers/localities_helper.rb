module LocalitiesHelper
  # Select de localidade dos formulários. Enquanto o app atende um município
  # só, o município não aparece: a lista traz só as localidades, com a sede
  # primeiro (Locality.ordered).
  #
  # O erro do belongs_to fica em :locality, não em :locality_id, então o
  # field_error_proc não marca o select: a classe is-invalid vem daqui.
  def locality_select(form, attribute = :locality_id, **html_options)
    invalid = form.object&.errors&.include?(attribute.to_s.delete_suffix("_id").to_sym)
    classes = token_list("form-select", html_options.delete(:class), "is-invalid": invalid)
    form.collection_select attribute, Locality.ordered, :id, :name,
                           { prompt: "Selecione a localidade" }, { class: classes, required: true, **html_options }
  end
end
