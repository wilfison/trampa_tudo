module JobPostingsHelper
  def job_posting_status_badge(job_posting)
    case job_posting.status
    when :open
      ui.badge "Aberta até #{l(job_posting.deadline_on, format: :short)}", variant: :success, icon: "calendar-check"
    when :closed
      return ui.badge("Encerrada pela moderação", variant: :danger, icon: "shield-lock") if job_posting.closed_by_admin?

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

  # "Pacoval, Prainha/PA". A sede ("Prainha (Sede)") já tem o nome do
  # município: vira só "Prainha/PA".
  def job_posting_place(job_posting)
    municipality = job_posting.municipality
    city = "#{municipality.name}/#{municipality.state}"
    locality = job_posting.locality.name
    locality.start_with?(municipality.name) ? city : "#{locality}, #{city}"
  end

  # Tipos do schema.org que o Google Vagas aceita.
  SCHEMA_EMPLOYMENT_TYPES = {
    "clt" => "FULL_TIME", "temporario" => "TEMPORARY", "freela" => "CONTRACTOR", "diaria" => "PER_DIEM",
    "bico" => "OTHER"
  }.freeze

  # Marcação JobPosting do schema.org (JSON-LD), para o Google Vagas.
  # Sem baseSalary: o salário é texto livre, e o Google pede valor e unidade.
  def job_posting_structured_data(job_posting)
    municipality = job_posting.municipality
    data = {
      "@context": "https://schema.org",
      "@type": "JobPosting",
      title: job_posting.title,
      description: simple_format(job_posting.description).to_str,
      datePosted: job_posting.created_at.to_date.iso8601,
      validThrough: job_posting.deadline_on.in_time_zone.end_of_day.iso8601,
      employmentType: SCHEMA_EMPLOYMENT_TYPES.fetch(job_posting.employment_type),
      hiringOrganization: { "@type": "Organization", name: job_posting.user.name },
      jobLocation: {
        "@type": "Place",
        address: { "@type": "PostalAddress", addressLocality: municipality.name, addressRegion: municipality.state,
                   addressCountry: "BR" }
      }
    }
    if job_posting.remoto?
      data[:jobLocationType] = "TELECOMMUTE"
      data[:applicantLocationRequirements] = { "@type": "Country", name: "Brasil" }
    end
    data
  end
end
