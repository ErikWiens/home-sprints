class ApplicationController < ActionController::Base
  include Authentication
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private
    # Returns to the page the person was on, filters included.
    def back(**flash_and_options)
      redirect_back_or_to root_path, status: :see_other, allow_other_host: false, **flash_and_options
    end

    def problems(record) = record.errors.full_messages.to_sentence
end
