module AdminHelper
  def admin_job_posting_closure_button(job_posting, **options)
    url = admin_job_posting_closure_path(job_posting)
    if job_posting.closed_by_admin?
      ui.button "Reabrir", url:, method: :delete, icon: "unlock", confirm: "Reabrir a vaga \"#{job_posting.title}\"?",
                           **options
    else
      ui.button "Encerrar", url:, method: :post, variant: :danger, icon: "lock", **options,
                            confirm: "Encerrar a vaga \"#{job_posting.title}\"? Ela sai das listas e o autor não reabre."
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

  def admin_user_state_options
    [ [ "Ativas", "active" ], [ "Suspensas", "suspended" ], [ "Admins", "admin" ] ]
  end
end
