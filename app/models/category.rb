# Seção de vagas, como as de um fórum. A URL usa o slug (/categorias/construcao).
class Category < ApplicationRecord
  SLUG_FORMAT = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/

  has_many :job_postings, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }

  before_validation :generate_slug, if: -> { slug.blank? }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :slug, presence: true, uniqueness: true, format: { with: SLUG_FORMAT }
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :ordered, -> { order(:position, :name) }

  def to_param
    slug
  end

  private
    def generate_slug
      self.slug = name.to_s.parameterize
    end
end
