class BoardsController < ApplicationController
  before_action :set_member_board, only: %i[show update]

  def index
    @boards = Current.user.boards.listed.includes(:users, :memberships)
  end

  def show
    @people = @board.users.order(:name)
    @others = User.where.not(id: @people).order(:name)
  end

  def create
    board = Board.new(params.expect(board: [ :name ]))
    board.creator = Current.user
    board.save ? redirect_to(board_backlog_path(board), notice: "#{board.name} is ready. Only you can see it", status: :see_other) : back(alert: problems(board))
  end

  def update
    @board.update(params.expect(board: %i[name sprint_length_days archived])) ? back(notice: "Saved") : back(alert: problems(@board))
  end

  private
    def set_member_board = @board = Current.user.boards.find(params[:id])
end
