# A gem só faz esta faxina a cada 100 ocorrências gravadas: com poucos erros, os
# resolvidos passariam do prazo de destroy_after. Mesma regra, uma vez por dia.
class ClearResolvedErrorsJob < ApplicationJob
  def perform
    SolidErrors::Occurrence.transaction do
      SolidErrors::Occurrence.where(error: SolidErrors::Error.resolved)
                             .where(created_at: ...SolidErrors.destroy_after.ago).delete_all
      SolidErrors::Error.resolved.where.missing(:occurrences).delete_all
    end
  end
end
