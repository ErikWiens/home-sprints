class Sprint < ApplicationRecord
  class AlreadyStarted < StandardError; end

  enum :state, { future: 0, active: 1, closed: 2 }
  belongs_to :board
  has_many :stories, -> { order(:position, :id) }

  normalizes :goal, with: ->(g) { g.strip.presence }
  scope :upcoming, -> { future.order(:number) }

  # Removes a planned sprint; its stories go to the top of the backlog.
  def remove!
    raise ActiveRecord::RecordNotDestroyed, "Only a future sprint can be removed" unless future?

    transaction do
      moved, waiting = stories.to_a, board.backlog.to_a
      moved.each { |s| s.update!(sprint: nil) }
      Story.renumber(moved + waiting)
      reload.destroy!
    end
  end

  def name = "Sprint #{number}"
  def ends_on = starts_on + (length_days - 1)
  def day = (Date.current - starts_on).to_i + 1
  def days_overdue = [ day - length_days, 0 ].max
end
