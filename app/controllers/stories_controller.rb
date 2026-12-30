class StoriesController < ApplicationController
  before_action :set_board, only: :create
  before_action :set_story, except: :create

  def show
    @files = @story.files.where(comment_id: nil).with_attached_file.to_a
    @removed = StoryFile.removed.where(story: @story).with_attached_file.order(removed_at: :desc).select { |f| f.managed_by?(Current.user) }
    @epics = @board.epics.open.to_a | [ @story.epic ].compact
    @people = @board.users.order(:name).to_a | [ @story.owner ].compact
    @other_boards = Current.user.boards.open.listed.includes(:memberships).where.not(id: @board.id)
  end

  def create
    story = @board.stories.new(params.expect(story: %i[title sprint_id epic_id]))
    story.save ? back(notice: "Story added") : back(alert: problems(story))
  end

  def update
    attributes = params.expect(story: %i[title description status points owner_id epic_id])
    @story.update(attributes) ? back(notice: "Saved") : back(alert: problems(@story))
  end

  # Moves the story within its board. `to` is "list:backlog", "list:<sprint id>",
  # "before:<story id>" or "after:<story id>".
  def move
    kind, id = params.expect(:to).split(":", 2)
    options = { status: params[:status].presence }
    case kind
    when "list"
      options[:sprint] = id == "backlog" ? nil : @board.sprints.find(id)
    when "before", "after"
      neighbour = @board.stories.find(id)
      options.merge!(:sprint => neighbour.sprint, kind.to_sym => neighbour)
    else
      return head :bad_request
    end
    @story.place!(**options)
    back notice: "Moved to #{options[:status] ? @story.status_label : @story.list_name}"
  rescue ActiveRecord::RecordInvalid => e
    back alert: problems(e.record)
  end

  # Moves the story to another board.
  def transfer
    other = Current.user.boards.open.find(params.expect(:board))
    @story.move_to_board!(other)
    back notice: "Moved to the #{other.name} backlog"
  rescue ActiveRecord::RecordInvalid => e
    back alert: problems(e.record)
  end

  def destroy
    @story.destroy!
    redirect_to board_backlog_path(@board), notice: "Story deleted", status: :see_other
  end

  private
    def set_story
      @story = Current.user.stories.find(params[:id])
      @board = @story.board
    end
end
