class CommentsController < ApplicationController
  before_action { @story = Current.user.stories.find(params[:story_id]) }

  def create
    good, problems = StoryFile.check(params[:files])
    comment = @story.comments.new(params.expect(comment: [ :body ]))
    comment.user = Current.user
    comment.only_files = good.any?
    return back(alert: (problems.presence || [ "Write something or add a file first" ]).to_sentence) unless comment.save

    StoryFile.add!(good, story: @story, user: Current.user, comment: comment)
    problems.any? ? back(alert: "Comment added, but #{problems.to_sentence}") : back
  end

  def destroy
    @story.comments.where(user: Current.user).find(params[:id]).destroy!
    back notice: "Comment deleted"
  end
end
