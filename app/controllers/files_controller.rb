class FilesController < ApplicationController
  before_action :set_file, except: :create
  before_action :require_manager, only: %i[destroy restore]
  content_security_policy false, only: :show

  def create
    story = Current.user.stories.find(params[:story_id])
    good, problems = StoryFile.check(params[:files])
    added = StoryFile.add!(good, story: story, user: Current.user)
    problems << "Choose a file first" if added.empty? && problems.empty?
    return back(alert: problems.to_sentence) if problems.any?
    back notice: "#{helpers.pluralize(added.size, "file")} added"
  end

  # Checks access every time. The browser may keep a copy, but has to ask before
  # using it, so someone taken off a board can't open its files.
  def show
    return head :not_found if @file.removed_at

    expires_in 0, must_revalidate: true
    response.headers["Content-Security-Policy"] = "default-src 'self'; style-src 'unsafe-inline'; frame-ancestors 'none'"
    return unless stale?(etag: @file.checksum, template: false, public: false)

    blob = @file.file.blob
    response.headers["Content-Type"] = blob.content_type
    response.headers["Content-Length"] = blob.byte_size.to_s
    response.headers["Content-Disposition"] = ActionDispatch::Http::ContentDisposition.format(disposition: "inline", filename: blob.filename.sanitized)
    self.response_body = Enumerator.new { |out| blob.download { |chunk| out << chunk } }
  end

  def destroy
    @file.remove!
    back notice: "#{@file.filename} removed. You can restore it until #{helpers.short_date(@file.erased_on)}"
  end

  def restore
    @file.restore!
    back notice: "#{@file.filename} restored"
  end

  private
    def set_file
      @file = StoryFile.where(story_id: Current.user.stories.select(:id)).find(params[:id])
    end

    def require_manager
      head :forbidden unless @file.managed_by?(Current.user)
    end
end
