require "open3"

# Proves that backups work: restores the latest one to a temporary file and looks
# for this check's own row in it. Finding the row means the backup can be read
# and is up to date.
class BackupCheck < ApplicationRecord
  TRIES = 6
  WAIT = 20.seconds # the backup is sent every 10 seconds

  scope :finished, -> { where.not(finished_at: nil) }

  class << self
    def on? = ENV["BACKUPS_BUCKET"].present?

    # The latest finished check, if it failed.
    def failing = on? ? finished.order(:id).last&.then { |check| check if check.problem } : nil

    # Once a day, or an hour after one that failed or never finished.
    def due?
      last = order(:id).last
      return true if last.nil?
      last.created_at < (last.finished_at && last.problem.nil? ? 1.day.ago : 1.hour.ago)
    end

    def start!
      where(finished_at: nil).update_all(finished_at: Time.current, problem: "It didn't finish")
      where(created_at: ..30.days.ago).delete_all
      create!
    end
  end

  def run!(tries: TRIES, wait: WAIT)
    problem = nil
    tries.times do
      sleep wait
      problem = look or break
    end
    Rails.logger.error("Backup check failed: #{problem}") if problem
    update!(finished_at: Time.current, problem: problem)
  end

  private
    # Returns what's wrong, or nil.
    def look
      Dir.mktmpdir("backup-check") do |dir|
        copy = File.join(dir, "copy.sqlite3")
        output, status = Open3.capture2e("litestream", "restore", "-config", ENV.fetch("LITESTREAM_CONFIG", "config/litestream.yml"),
          "-integrity-check", "full", "-o", copy, ENV.fetch("LITESTREAM_DATABASE", "/rails/storage/production.sqlite3"), chdir: Rails.root.to_s)
        next "Couldn't restore: #{output.last(500)}" unless status.success?

        database = SQLite3::Database.new(copy, readonly: true)
        begin
          "The backup is out of date" if database.get_first_value("SELECT 1 FROM backup_checks WHERE id = ?", [ id ]).nil?
        ensure
          database.close
        end
      end
    rescue SystemCallError, SQLite3::Exception => error
      error.message
    end
end
