module AdminHelper
  AUDIT_METADATA_LABELS = {
    "count" => "Denúncias revisadas", "reports" => "Denúncias", "author_id" => "Autor (id)", "from" => "De",
    "to" => "Para", "name" => "Nome", "slug" => "Slug", "position" => "Posição",
    "moderated_job_postings" => "Vagas encerradas pela moderação", "reason" => "Motivo"
  }.freeze

  # Vagas com denúncia na fila, para o badge da sidebar.
  def admin_pending_reports_count
    @admin_pending_reports_count ||= Report.queued.distinct.count(:job_posting_id)
  end

  def admin_unresolved_errors_count
    @admin_unresolved_errors_count ||= SolidErrors::Error.unresolved.count
  end

  # controllers: os que marcam o item como ativo.
  def admin_sidebar_link(label, path, icon:, controllers:, badge: nil)
    current = controllers.include?(controller_name)
    link_to path, class: token_list("admin-sidebar-link", active: current), aria: { current: ("page" if current) } do
      safe_join([ ui.icon(icon), tag.span(label, class: "flex-grow-1"), badge ].compact)
    end
  end

  # until_id: a denúncia mais nova que o admin viu (Report.review!).
  def admin_report_review_buttons(job_posting, until_id:)
    safe_join([
      ui.button("Resolver", url: admin_job_posting_report_review_path(job_posting, outcome: "resolved", until_id:),
                            method: :post, variant: :success, size: :sm, icon: "check-lg",
                            confirm: "Marcar as denúncias desta vaga como resolvidas?"),
      ui.button("Descartar", url: admin_job_posting_report_review_path(job_posting, outcome: "dismissed", until_id:),
                             method: :post, size: :sm, icon: "x-lg",
                             confirm: "Descartar as denúncias desta vaga (sem procedência)?")
    ])
  end

  def admin_user_state_badge(user)
    if user.suspended? then ui.badge("Suspensa", variant: :danger)
    elsif user.admin? then ui.badge("Admin", variant: :primary)
    else ui.badge("Ativa", variant: :success)
    end
  end
  # pending_reports: as denúncias pendentes que o admin vê. Encerrar pelo modal as resolve,
  # e o motivo mais denunciado vem marcado.
  def admin_job_posting_closure_button(job_posting, pending_reports: [], **options)
    if job_posting.closed_by_admin?
      ui.button "Reabrir", url: admin_job_posting_closure_path(job_posting), method: :delete, icon: "unlock",
                           confirm: "Reabrir a vaga \"#{job_posting.title}\"?", **options
    else
      modal_id = "closure-modal-#{job_posting.id}"
      content_for :modals, render("admin/job_postings/closure_modal", job_posting:, modal_id:, pending_reports:)
      ui.button "Encerrar", variant: :danger, icon: "lock", data: { bs_toggle: "modal", bs_target: "##{modal_id}" },
                            **options
    end
  end

  # Pares [rótulo, valor] dos motivos, com a contagem dos denunciados.
  def admin_closure_reason_options(reason_counts)
    enum_options(Report, :reason).map do |label, value|
      count = reason_counts[value]
      [ count ? "#{label} (#{pluralize(count, 'denúncia', plural: 'denúncias')})" : label, value ]
    end
  end

  # Admin não é suspenso pelo painel: sem botão (Admin::SuspensionsController também recusa).
  def admin_user_suspension_button(user, suffix: nil, **options)
    url = admin_user_suspension_path(user)
    if user.suspended?
      ui.button [ "Reativar", suffix ].compact.join(" "), url:, method: :delete, icon: "arrow-counterclockwise",
                            confirm: "Reativar a conta de #{user.name}?", **options
    elsif !user.admin?
      ui.button [ "Suspender", suffix ].compact.join(" "), url:, method: :post, variant: :danger, icon: "slash-circle", **options,
                             confirm: "Suspender a conta de #{user.name}? Ela sai do sistema e as vagas somem."
    end
  end

  def admin_audit_event_actor(event)
    if event.actor
      link_to event.actor.name, admin_audit_events_path(user_id: event.actor_id)
    else
      tag.span "Conta excluída", class: "text-body-secondary"
    end
  end

  # O alvo pode ter sido apagado: sobra o rótulo copiado, ou só o id.
  def admin_audit_event_subject(event)
    # Evento da própria conta (login, troca de e-mail): o autor já diz quem é.
    return if event.subject_type == "User" && event.subject_id == event.actor_id

    label = event.subject_label || "##{event.subject_id}"
    case event.subject
    when JobPosting then link_to label, admin_job_posting_path(event.subject)
    when User then link_to label, admin_audit_events_path(user_id: event.subject_id)
    when nil then event.subject_id ? "#{label} (não existe mais)" : nil
    else label
    end
  end

  def admin_audit_event_details(event)
    details = event.metadata.map do |key, value|
      "#{AUDIT_METADATA_LABELS.fetch(key, key)}: #{value.is_a?(Array) ? value.join(' → ') : value}"
    end
    details << "IP #{event.ip_address}" if event.ip_address
    details.join(" · ")
  end

  def admin_audit_action_options
    AuditEvent::ACTIONS.map { |key, label| [ label, key ] }
  end

  def admin_user_state_options
    [ [ "Ativas", "active" ], [ "Suspensas", "suspended" ], [ "Admins", "admin" ] ]
  end
end
