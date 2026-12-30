# A backlog with its own epics and sprints. Home is the one everybody shares.
# Any other board is private to its creator until they share it.
class Board < ApplicationRecord
  SPRINT_LENGTHS = [ 7, 14, 21 ].freeze

  belongs_to :creator, class_name: "User", optional: true
  has_many :memberships
  has_many :users, through: :memberships
  has_many :epics
  has_many :sprints
  has_many :stories

  scope :open, -> { where(archived: false) }
  scope :listed, -> { order(home: :desc, name: :asc, id: :asc) }

  normalizes :name, with: ->(n) { n.strip }
  validates :name, presence: true
  validates :sprint_length_days, inclusion: { in: SPRINT_LENGTHS }
  validate { errors.add(:base, "Home can't be archived") if home? && archived? }
  after_create { memberships.create!(user: creator) if creator && !home? }

  def self.home = find_by(home: true) || create!(name: "Home", home: true)

  def backlog = stories.backlog
  def current_sprint = sprints.active.first
  def upcoming_sprints = sprints.upcoming
  def next_sprint_number = (sprints.maximum(:number) || 0) + 1
  def add_sprint! = sprints.create!(number: next_sprint_number)

  # Closes the active sprint and starts the next one. Unfinished stories move to
  # the top of the new sprint and keep their status and points.
  #
  # `closing` is the sprint the person saw as active. If someone else has started
  # the next sprint in the meantime, this raises instead of starting two.
  def start_next_sprint!(closing:, goal: nil)
    transaction do
      previous = current_sprint
      raise Sprint::AlreadyStarted if previous&.id != closing&.id

      sprint = upcoming_sprints.first || add_sprint!
      previous&.update!(state: :closed, closed_on: Date.current)
      sprint.update!(state: :active, goal: goal, starts_on: Date.current, length_days: sprint_length_days)

      if previous
        carried = previous.stories.where.not(status: :done).to_a
        planned = sprint.stories.to_a
        carried.each { |s| s.update!(sprint: sprint, carried_count: s.carried_count + 1) }
        Story.renumber(carried + planned)
      end
      sprint
    end
  end

  def private? = !home? && memberships.size < 2
  def managed_by?(user) = !home? && creator_id == user.id

  def share_with!(user) = memberships.find_or_create_by!(user: user)

  # Takes someone off the board. Their unfinished stories become unassigned.
  def remove!(user)
    raise ActiveRecord::RecordNotDestroyed, "Home is always shared" if home?
    raise ActiveRecord::RecordNotDestroyed, "The person who made a board can't leave it" if user.id == creator_id

    transaction do
      stories.where(owner: user).where.not(status: :done).find_each { |s| s.update!(owner: nil) }
      memberships.find_by!(user: user).destroy!
    end
  end
end
