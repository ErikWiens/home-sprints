class BackupCheckJob < ApplicationJob
  # Queued when someone opens a sprint.
  def self.daily
    perform_later(BackupCheck.start!) if BackupCheck.on? && BackupCheck.due?
  end

  def perform(check) = check.run!
end
