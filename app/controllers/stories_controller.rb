class StoriesController < ApplicationController
  before_action :set_story, except: :create

  def show
    @epics = Epic.open.to_a | [ @story.epic ].compact
  end

  def create
    story = Story.new(params.expect(story: %i[title sprint_id epic_id]))
    story.save ? back(notice: "Story added") : back(alert: problems(story))
  end

  def update
    attributes = params.expect(story: %i[title description status points owner_id epic_id])
    @story.update(attributes) ? back(notice: "Saved") : back(alert: problems(@story))
  end

  # `to` is "list:backlog", "list:<sprint id>", "before:<story id>" or "after:<story id>".
  def move
    kind, id = params.expect(:to).split(":", 2)
    options = { status: params[:status].presence }
    case kind
    when "list"
      options[:sprint] = id == "backlog" ? nil : Sprint.find(id)
    when "before", "after"
      neighbour = Story.find(id)
      options.merge!(:sprint => neighbour.sprint, kind.to_sym => neighbour)
    else
      return head :bad_request
    end
    @story.place!(**options)
    back notice: "Moved to #{options[:status] ? @story.status_label : @story.list_name}"
  rescue ActiveRecord::RecordInvalid => e
    back alert: problems(e.record)
  end

  def destroy
    @story.destroy!
    redirect_to backlog_path, notice: "Story deleted", status: :see_other
  end

  private
    def set_story = @story = Story.find(params[:id])
end
