class SprintsController < ApplicationController
  before_action :set_board, except: %i[update destroy]
  before_action :set_sprint, only: %i[update destroy]

  # The active sprint's board.
  def show
    @sprint = @board.current_sprint
    all = @sprint ? @sprint.stories.includes(:epic, :owner).to_a : []
    @filter = StoryFilter.new(params)
    @file_counts = StoryFile.counts(all)
    EraseRemovedFilesJob.daily
    BackupCheckJob.daily
    @total = all.sum { |s| s.points || 0 }
    @finished = all.select(&:done?).sum { |s| s.points || 0 }
    @columns = Story.statuses.keys.index_with { |status| @filter.apply(all).select { |s| s.status == status } }
  end

  # Past sprints, with a search over finished stories.
  def index
    @query = params[:q].to_s.strip
    @sprints = @board.sprints.closed.order(number: :desc).includes(stories: %i[epic owner])
    @found = @sprints.index_with do |sprint|
      sprint.stories.select { |s| @query.empty? || s.title.downcase.include?(@query.downcase) }
    end
    @found = @found.reject { |_, stories| stories.empty? } if @query.present?
  end

  def create
    back notice: "#{@board.add_sprint!.name} added"
  end

  def update
    return back(alert: "#{@sprint.name} is closed") if @sprint.closed?
    @sprint.update!(params.expect(sprint: [ :goal ]))
    back notice: "Goal saved"
  end

  def destroy
    @sprint.remove!
    back notice: "#{@sprint.name} removed. Its stories are at the top of the backlog"
  end

  def start
    sprint = @board.start_next_sprint!(closing: @board.sprints.find_by(id: params[:closing]), goal: params[:goal])
    redirect_to board_page_path(@board), notice: "#{sprint.name} started", status: :see_other
  rescue Sprint::AlreadyStarted
    redirect_to board_page_path(@board), alert: "The next sprint was already started. Here it is", status: :see_other
  end

  private
    def set_sprint = @sprint = Current.user.sprints.find(params[:id])
end
