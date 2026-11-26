# Seção de vagas, como as de um fórum. A URL usa o slug (/categorias/construcao).
class Category < ApplicationRecord
  SLUG_FORMAT = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/
  NAME_MAX_LENGTH = 50

  has_many :job_postings, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }

  # No before_validation, não no normalizes: este também valeria nas consultas, e
  # /categorias/CONSTRUCAO responderia igual à URL canônica.
  before_validation :normalize_slug

  validates :name, presence: true, uniqueness: { case_sensitive: false }, length: { maximum: NAME_MAX_LENGTH }
  validates :slug, presence: true, uniqueness: true, format: { with: SLUG_FORMAT }, length: { maximum: NAME_MAX_LENGTH }
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :ordered, -> { order(:position, :name) }

  # O slug gravado: num form reexibido com erro, o digitado (e talvez inválido)
  # iria para a action e daria 404.
  def to_param
    persisted? ? slug_in_database : slug
  end

  private
    def normalize_slug
      self.slug = slug.to_s.strip.downcase.presence ||
                  name.to_s.parameterize.truncate(NAME_MAX_LENGTH, separator: "-", omission: "").delete_suffix("-")
    end
end
