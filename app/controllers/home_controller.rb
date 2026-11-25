# Home em seções, como um fórum: cada categoria com vaga aberta mostra as mais recentes.
class HomeController < ApplicationController
  # Teto das listas (categoria, minhas vagas e candidaturas) até a paginação com pagy.
  JOB_POSTINGS_LIMIT = 50
  SECTION_LIMIT = 5

  allow_unauthenticated_access

  def index
    listed = JobPosting.visible.open
    @job_postings_by_category = latest_per_category(listed).group_by(&:category_id)
    # As seções saem das vagas carregadas: a contagem é outra consulta e pode
    # divergir se uma vaga fechar entre as duas.
    @categories = Category.ordered.where(id: @job_postings_by_category.keys).load
    @category_counts = listed.group(:category_id).count
    # Sem o counter_cache: ele conta também as candidaturas de contas suspensas.
    @application_counts = JobApplication.visible.where(job_posting_id: @job_postings_by_category.values.flatten)
                                        .group(:job_posting_id).count
  end

  private
    # Window function: uma consulta para todas as seções, em vez de uma por categoria.
    def latest_per_category(scope)
      ranked = scope.select("job_postings.*, ROW_NUMBER() OVER (PARTITION BY job_postings.category_id " \
                            "ORDER BY job_postings.created_at DESC) AS category_rank")
      JobPosting.from(ranked, :job_postings).where(category_rank: ..SECTION_LIMIT).recent
                .includes(:user, :locality).to_a
    end
end
