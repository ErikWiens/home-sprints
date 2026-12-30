class MembershipsController < ApplicationController
  before_action :set_board

  # Only the person who made a board can share it.
  def create
    return head :forbidden unless @board.managed_by?(Current.user)
    person = User.find(params.expect(:user_id))
    @board.share_with!(person)
    back notice: "#{person.name} can now see #{@board.name}"
  end

  # The person who made the board can remove others. Anyone else can only leave.
  def destroy
    person = @board.users.find(params[:id])
    leaving = person == Current.user
    return head :forbidden unless leaving || @board.managed_by?(Current.user)
    @board.remove!(person)
    if leaving
      redirect_to boards_path, notice: "You left #{@board.name}", status: :see_other
    else
      back notice: "#{person.name} can no longer see #{@board.name}"
    end
  end
end
