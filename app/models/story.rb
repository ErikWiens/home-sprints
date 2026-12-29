class Story < ApplicationRecord
  POINTS = [ 1, 2, 3, 5, 8, 13 ].freeze
  STATUS_LABELS = { "todo" => "To do", "doing" => "Doing", "waiting" => "Waiting", "done" => "Done" }.freeze

  belongs_to :sprint, optional: true
  belongs_to :epic, optional: true
  belongs_to :owner, class_name: "User", optional: true
  has_many :comments, -> { order(:created_at) }, dependent: :destroy
  has_many :events, -> { order(created_at: :desc, id: :desc) }, dependent: :delete_all

  enum :status, { todo: 0, doing: 1, waiting: 2, done: 3 }, validate: true

  scope :backlog, -> { where(sprint_id: nil).order(:position, :id) }

  normalizes :title, with: ->(t) { t.strip }
  validates :title, presence: true
  validates :points, inclusion: { in: POINTS }, allow_nil: true
  validate :done_only_in_active_sprint, :closed_sprints_stay_as_they_were

  before_validation :reopen_when_moved
  before_save { self.completed_at = done? ? Time.current : nil if status_changed? }
  before_create { self.position = (Story.where(sprint_id: sprint_id).maximum(:position) || 0) + 1 }
  after_create { record("created") }
  after_update :record_changes

  # Saves the order of the given stories, which make up one whole list.
  def self.renumber(stories)
    stories.each.with_index(1) { |s, i| s.update_columns(position: i) if s.position != i }
  end

  # Moves the story to a list, next to another story or at the end.
  def place!(sprint:, before: nil, after: nil, status: nil)
    transaction do
      self.sprint = sprint
      self.status = status if status
      save!
      list = Story.where(sprint_id: sprint_id).where.not(id: id).order(:position, :id).to_a
      index = list.index(before) if before
      index = list.index(after)&.+(1) if after
      Story.renumber(list.insert(index || list.size, self))
    end
  end

  def status_label = STATUS_LABELS[status]
  def list_name = sprint&.name || "Backlog"

  private
    def reopen_when_moved
      self.status = :todo if persisted? && sprint_id_changed? && done? && !status_changed?
    end

    def done_only_in_active_sprint
      return unless done? && (status_changed? || sprint_id_changed?)
      errors.add(:base, "Only a story in the active sprint can be marked done") unless sprint&.active?
    end

    def closed_sprints_stay_as_they_were
      return unless sprint&.closed?
      if sprint_id_changed?
        errors.add(:base, "#{sprint.name} is closed")
      elsif status_changed? || points_changed?
        errors.add(:base, "#{sprint.name} is closed, so status and points can't change. Move the story to reopen it")
      end
    end

    def record(kind, from = nil, to = nil)
      events.create!(user: Current.user, kind: kind, from_value: from, to_value: to)
    end

    def record_changes
      changes = saved_changes
      if (ids = changes["sprint_id"])
        from, to = ids.map { |i| i ? Sprint.find(i).name : "Backlog" }
        record(changes.key?("carried_count") ? "carried" : "sprint", from, to)
      end
      record("status", *changes["status"].map { |s| STATUS_LABELS[s] }) if changes.key?("status")
      record("points", *changes["points"].map { |p| p&.to_s }) if changes.key?("points")
      record("owner", *changes["owner_id"].map { |i| i && User.find_by(id: i)&.name }) if changes.key?("owner_id")
      record("epic", *changes["epic_id"].map { |i| i && Epic.find_by(id: i)&.name }) if changes.key?("epic_id")
      record("title", *changes["title"]) if changes.key?("title")
      record("description") if changes.key?("description")
    end
end
