class Setting < ApplicationRecord
  LENGTHS = [ 7, 14, 21 ].freeze
  validates :sprint_length_days, inclusion: { in: LENGTHS }

  def self.current = first || create!
end
