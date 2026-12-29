class BacklogController < ApplicationController
  def show
    @filter = StoryFilter.new(params)
    stories = Story.includes(:epic, :owner).order(:position, :id).group_by(&:sprint_id)
    @sprints = [ Sprint.current, *Sprint.upcoming ].compact
    @lists = [ *@sprints, nil ].map { |sprint| [ sprint, stories.fetch(sprint&.id, []) ] }
    @unpointed = @lists.sum { |_, list| list.count { |s| s.points.nil? } }
    @next = @sprints.find(&:future?)
  end
end
