class BacklogController < ApplicationController
  before_action :set_board

  def show
    @filter = StoryFilter.new(params)
    stories = @board.stories.includes(:epic, :owner).order(:position, :id).group_by(&:sprint_id)
    @sprints = [ @board.current_sprint, *@board.upcoming_sprints ].compact
    @lists = [ *@sprints, nil ].map { |sprint| [ sprint, stories.fetch(sprint&.id, []) ] }
    @unpointed = @lists.sum { |_, list| list.count { |s| s.points.nil? } }
    @file_counts = StoryFile.counts(@lists.flat_map(&:last))
    @next = @sprints.find(&:future?)
  end
end
