# Filtros de /admin/vagas: os da lista pública mais o autor, e todas as
# situações por padrão (o admin modera também as encerradas).
class JobPosting::AdminFilter < JobPosting::Filter
  attribute :user_id, :integer

  def apply(scope)
    scope = super
    selected_user ? scope.where(user: selected_user) : scope
  end

  def any?
    super || selected_user.present?
  end

  def default_status
    "all"
  end

  def selected_user
    return @selected_user if defined?(@selected_user)

    @selected_user = User.find_by(id: user_id) if user_id
  end
end
