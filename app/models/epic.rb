class Epic < ApplicationRecord
  COLORS = %w[#e0592a #7a5bd6 #3c9a4b #1f8fb8 #c2387f #a87900 #5d6470].freeze

  has_many :stories
  scope :open, -> { where(archived: false).order(:name) }

  normalizes :name, with: ->(n) { n.strip }
  validates :name, presence: true, uniqueness: { case_sensitive: false }
  before_validation { self.color ||= COLORS[Epic.count % COLORS.size] }
end
