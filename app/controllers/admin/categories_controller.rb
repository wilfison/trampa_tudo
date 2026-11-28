class Admin::CategoriesController < Admin::BaseController
  before_action :set_category, only: %i[ edit update destroy ]

  def index
    @categories = Category.ordered.load
    @job_posting_counts = JobPosting.group(:category_id).count
  end

  def new
    @category = Category.new
  end

  def create
    @category = Category.new(category_params)

    if AuditEvent.record("category.create", subject: @category) { @category.save }
      redirect_to admin_categories_path, notice: "Categoria \"#{@category.name}\" criada.", status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if update_category
      redirect_to admin_categories_path, notice: "Categoria \"#{@category.name}\" atualizada.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # Categoria com vaga não sai (restrict_with_error): a vaga exige uma.
  def destroy
    if AuditEvent.record("category.destroy", subject: @category) { @category.destroy }
      redirect_to admin_categories_path, notice: "Categoria \"#{@category.name}\" removida.", status: :see_other
    else
      redirect_to admin_categories_path, status: :see_other,
                                         alert: "A categoria \"#{@category.name}\" tem vagas e não pode ser removida."
    end
  end

  private
    def set_category
      @category = Category.find_by!(slug: params[:id])
    end

    def update_category
      Category.transaction do
        @category.update(category_params).tap do |updated|
          changes = @category.saved_changes.slice("name", "slug", "position")
          AuditEvent.record("category.update", subject: @category, **changes) if updated && changes.any?
        end
      end
    end

    def category_params
      params.expect(category: %i[ name slug position ])
    end
end
