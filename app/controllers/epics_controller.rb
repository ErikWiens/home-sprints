class EpicsController < ApplicationController
  def index
    @epics = Epic.order(:archived, :name).includes(:stories)
  end

  def show
    @epic = Epic.find(params[:id])
    stories = @epic.stories.includes(:epic, :owner, :sprint).order(:position, :id)
    @open = stories.reject(&:done?)
    @finished = stories.select(&:done?).sort_by { |s| s.completed_at || s.updated_at }.reverse
  end

  def create
    epic = Epic.new(params.expect(epic: %i[name]))
    epic.save ? redirect_to(epic, status: :see_other) : back(alert: problems(epic))
  end

  def update
    epic = Epic.find(params[:id])
    epic.update(params.expect(epic: %i[name description archived])) ? back(notice: "Saved") : back(alert: problems(epic))
  end
end
