class CommentsController < ApplicationController
  def create
    comment = Story.find(params[:story_id]).comments.new(params.expect(comment: [ :body ]))
    comment.user = Current.user
    comment.save ? back : back(alert: "Write something first")
  end

  def destroy
    Current.user.comments.find(params[:id]).destroy!
    back notice: "Comment deleted"
  end
end
