module JobPostingsHelper
  def job_posting_status_badge(job_posting)
    case job_posting.status
    when :open
      ui.badge "Aberta até #{l(job_posting.deadline_on, format: :short)}", variant: :success, icon: "calendar-check"
    when :closed
      ui.badge "Encerrada", variant: :secondary, icon: "lock"
    when :expired
      ui.badge "Prazo vencido", variant: :warning, icon: "calendar-x"
    end
  end

  # Rótulo do valor de um enum, do pt-BR.yml
  # (activerecord.attributes.job_posting/employment_type.clt).
  def enum_label(record, attribute)
    value = record.public_send(attribute)
    record.class.human_attribute_name("#{attribute}.#{value}") if value
  end

  # Pares [rótulo, valor] para o select de um enum.
  def enum_options(model, attribute)
    model.public_send(attribute.to_s.pluralize).keys.map do |value|
      [ model.human_attribute_name("#{attribute}.#{value}"), value ]
    end
  end

  # Select de enum com is-invalid quando o atributo tem erro. Exige form com
  # model: a lista de valores vem da classe do form.object.
  def enum_select(form, attribute, prompt:)
    invalid = form.object.errors.include?(attribute)
    form.select attribute, enum_options(form.object.class, attribute), { prompt: },
                class: token_list("form-select", "is-invalid": invalid), required: true
  end

  # Select da lista /vagas: opcional, com a opção em branco para "todas".
  def filter_select(form, attribute, choices, selected:, blank:, label:)
    form.select attribute, choices, { include_blank: blank, selected: },
                class: "form-select", aria: { label: }
  end

  def filter_status_options
    [ [ "Abertas", "open" ], [ "Encerradas", "finished" ], [ "Todas", "all" ] ]
  end
end
