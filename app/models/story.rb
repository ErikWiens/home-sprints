class Story < ApplicationRecord
  POINTS = [ 1, 2, 3, 5, 8, 13 ].freeze
  STATUS_LABELS = { "todo" => "To do", "doing" => "Doing", "waiting" => "Waiting", "done" => "Done" }.freeze

  belongs_to :board
  belongs_to :sprint, optional: true
  belongs_to :epic, optional: true
  belongs_to :owner, class_name: "User", optional: true
  has_many :files, -> { kept.order(:id) }, class_name: "StoryFile"
  # Before comments and history go: files stay on disk for 30 days, in case a
  # backup has to be restored.
  before_destroy { files.update_all(removed_at: Time.current) }
  has_many :comments, -> { order(:created_at) }, dependent: :destroy
  has_many :events, -> { order(created_at: :desc, id: :desc) }, dependent: :delete_all

  enum :status, { todo: 0, doing: 1, waiting: 2, done: 3 }, validate: true

  scope :backlog, -> { where(sprint_id: nil).order(:position, :id) }

  normalizes :title, with: ->(t) { t.strip }
  validates :title, presence: true
  validates :points, inclusion: { in: POINTS }, allow_nil: true
  validate :everything_on_the_same_board
  validate :done_only_in_active_sprint, :closed_sprints_stay_as_they_were

  before_validation :reopen_when_moved
  before_save { self.completed_at = done? ? Time.current : nil if status_changed? }
  before_create { self.position = (siblings.maximum(:position) || 0) + 1 }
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
      list = siblings.where.not(id: id).order(:position, :id).to_a
      index = list.index(before) if before
      index = list.index(after)&.+(1) if after
      Story.renumber(list.insert(index || list.size, self))
    end
  end

  # Moves the story to the top of another board's backlog. Points, comments and
  # history come along. Its epic stays behind, because epics belong to one board.
  def move_to_board!(other)
    transaction do
      if sprint&.closed?
        errors.add(:base, "This story is part of #{sprint.name}, which is closed, so it stays on this board")
        raise ActiveRecord::RecordInvalid, self
      end
      waiting = other.backlog.to_a
      keep_owner = owner_id && other.memberships.exists?(user_id: owner_id)
      update!(board: other, sprint: nil, epic: nil, owner: keep_owner ? owner : nil)
      Story.renumber([ self, *waiting ])
    end
  end

  def status_label = STATUS_LABELS[status]
  def list_name = sprint&.name || "Backlog"

  private
    # The stories in the same list: one sprint, or one board's backlog.
    def siblings = Story.where(board_id: board_id, sprint_id: sprint_id)

    def everything_on_the_same_board
      errors.add(:base, "That sprint is on another board") if sprint && sprint.board_id != board_id
      errors.add(:base, "That epic is on another board") if epic && epic.board_id != board_id
      if owner_id && (owner_id_changed? || board_id_changed?) && !Membership.exists?(board_id: board_id, user_id: owner_id)
        errors.add(:base, "That person isn't on this board")
      end
    end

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
      if changes.key?("board_id")
        # No board names here: the other board may be private to someone.
        record("board")
      elsif (ids = changes["sprint_id"])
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
