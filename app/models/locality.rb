class Locality < ApplicationRecord
  belongs_to :municipality
  has_many :users, dependent: :restrict_with_error
  has_many :job_postings, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, uniqueness: { scope: :municipality_id, case_sensitive: false }
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :ordered, -> { order(:position, :name) }
end
