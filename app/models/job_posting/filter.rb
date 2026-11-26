# Busca e filtros da lista /vagas, base do JobPosting::AdminFilter. Valor fora da lista (de um link antigo ou
# digitado na URL) é ignorado em vez de dar erro.
class JobPosting::Filter
  include ActiveModel::Model
  include ActiveModel::Attributes

  STATUSES = %w[ open finished all ].freeze
  # A busca é pública e sem rate limit: termo enorme vira tsquery cara.
  QUERY_MAX_LENGTH = 100

  attribute :q, :string
  attribute :category, :string
  attribute :locality_id, :integer
  attribute :employment_type, :string
  attribute :work_mode, :string
  attribute :status, :string

  def apply(scope)
    scope = scope.where(category: selected_category) if selected_category
    scope = scope.where(locality: selected_locality) if selected_locality
    scope = scope.where(employment_type:) if valid_employment_type?
    scope = scope.where(work_mode:) if valid_work_mode?
    scope = by_status(scope)
    search_term ? scope.search(search_term) : scope.recent
  end

  # Algum filtro aplicado além do padrão (sem busca, situação padrão).
  def any?
    [ search_term, selected_category, selected_locality, valid_employment_type?, valid_work_mode? ].any? ||
      status_value != default_status
  end

  def search_term
    q.to_s.squish.first(QUERY_MAX_LENGTH).presence
  end

  def status_value
    STATUSES.include?(status) ? status : default_status
  end

  def default_status
    "open"
  end

  private
    def selected_category
      return @selected_category if defined?(@selected_category)

      @selected_category = Category.find_by(slug: category) if category.present?
    end

    def selected_locality
      return @selected_locality if defined?(@selected_locality)

      @selected_locality = Locality.find_by(id: locality_id) if locality_id
    end

    def valid_employment_type?
      JobPosting.employment_types.key?(employment_type)
    end

    def valid_work_mode?
      JobPosting.work_modes.key?(work_mode)
    end

    def by_status(scope)
      case status_value
      when "open" then scope.open
      when "finished" then scope.finished
      else scope
      end
    end
end
