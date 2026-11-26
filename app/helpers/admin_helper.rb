module AdminHelper
  def admin_user_state_options
    [ [ "Ativas", "active" ], [ "Suspensas", "suspended" ], [ "Admins", "admin" ] ]
  end
end
