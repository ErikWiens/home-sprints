class CommentsController < ApplicationController
  before_action { @story = Current.user.stories.find(params[:story_id]) }

  def create
    comment = @story.comments.new(params.expect(comment: [ :body ]))
    comment.user = Current.user
    comment.save ? back : back(alert: "Write something first")
  end

  def destroy
    @story.comments.where(user: Current.user).find(params[:id]).destroy!
    back notice: "Comment deleted"
  end
end
