class Sprint < ApplicationRecord
  class AlreadyStarted < StandardError; end

  enum :state, { future: 0, active: 1, closed: 2 }
  has_many :stories, -> { order(:position, :id) }

  normalizes :goal, with: ->(g) { g.strip.presence }
  scope :upcoming, -> { future.order(:number) }

  def self.current = active.first
  def self.next_number = (maximum(:number) || 0) + 1
  def self.add! = create!(number: next_number)

  # Closes the active sprint and starts the next one. Unfinished stories move to
  # the top of the new sprint and keep their status and points.
  #
  # `closing` is the sprint the person saw as active. If the other person has
  # started the next sprint in the meantime, this raises instead of starting two.
  def self.start_next!(closing:, goal: nil)
    transaction do
      previous = current
      raise AlreadyStarted if previous&.id != closing&.id

      sprint = upcoming.first || add!
      previous&.update!(state: :closed, closed_on: Date.current)
      sprint.update!(state: :active, goal: goal, starts_on: Date.current,
                     length_days: Setting.current.sprint_length_days)

      if previous
        carried = previous.stories.where.not(status: :done).to_a
        planned = sprint.stories.to_a
        carried.each { |s| s.update!(sprint: sprint, carried_count: s.carried_count + 1) }
        Story.renumber(carried + planned)
      end
      sprint
    end
  end

  # Removes a planned sprint; its stories go to the top of the backlog.
  def remove!
    raise ActiveRecord::RecordNotDestroyed, "Only a future sprint can be removed" unless future?

    transaction do
      moved, waiting = stories.to_a, Story.backlog.to_a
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
