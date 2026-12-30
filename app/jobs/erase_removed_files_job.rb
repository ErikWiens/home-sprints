class EraseRemovedFilesJob < ApplicationJob
  # Queued when someone opens a sprint, at most once a day.
  def self.daily
    perform_later if Rails.cache.write("erase-removed-files", true, unless_exist: true, expires_in: 1.day)
  end

  def perform = StoryFile.erase_expired!
end
