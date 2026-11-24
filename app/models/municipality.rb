class Municipality < ApplicationRecord
  has_many :localities, -> { ordered }, dependent: :restrict_with_error, inverse_of: :municipality

  normalizes :name, with: ->(name) { name.squish }
  normalizes :state, with: ->(state) { state.strip.upcase }

  validates :name, presence: true, uniqueness: { scope: :state, case_sensitive: false }
  validates :state, presence: true, format: { with: /\A[A-Z]{2}\z/, allow_blank: true }
end
