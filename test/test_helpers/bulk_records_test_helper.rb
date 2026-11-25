# Muitos registros de uma vez, para testar a paginação (20 por página) sem
# passar pelas validações uma a uma.
module BulkRecordsTestHelper
  def create_job_postings(count, user: users(:joao), category: categories(:construcao), **attributes)
    now = Time.current
    rows = Array.new(count) do |i|
      { title: "Vaga em lote #{i + 1}", description: "Descrição.", user_id: user.id, category_id: category.id,
        locality_id: localities(:sede).id, employment_type: "bico", work_mode: "presencial",
        deadline_on: Date.current + 10, created_at: now - i.minutes, updated_at: now, **attributes }
    end
    JobPosting.insert_all!(rows)
  end
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include BulkRecordsTestHelper
end
