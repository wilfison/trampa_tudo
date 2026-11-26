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

  def admin_user_state_options
    [ [ "Ativas", "active" ], [ "Suspensas", "suspended" ], [ "Admins", "admin" ] ]
  end
end
