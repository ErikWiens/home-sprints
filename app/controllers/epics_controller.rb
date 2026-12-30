class EpicsController < ApplicationController
  before_action :set_board, only: %i[index create]
  before_action :set_epic, only: %i[show update]

  def index
    @epics = @board.epics.order(:archived, :name).includes(:stories)
  end

  def show
    stories = @epic.stories.includes(:epic, :owner, :sprint).order(:position, :id)
    @open = stories.reject(&:done?)
    @finished = stories.select(&:done?).sort_by { |s| s.completed_at || s.updated_at }.reverse
  end

  def create
    epic = @board.epics.new(params.expect(epic: %i[name]))
    epic.save ? redirect_to(epic, status: :see_other) : back(alert: problems(epic))
  end

  def update
    @epic.update(params.expect(epic: %i[name description archived])) ? back(notice: "Saved") : back(alert: problems(@epic))
  end

  private
    def set_epic
      @epic = Current.user.epics.find(params[:id])
      @board = @epic.board
    end
end
