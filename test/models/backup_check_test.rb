require "test_helper"

class BackupCheckTest < ActiveSupport::TestCase
  setup do
    @before = ENV.to_h.slice("BACKUPS_BUCKET", "PATH", "LITESTREAM_DATABASE")
    @dir = Dir.mktmpdir
    ENV["BACKUPS_BUCKET"] = "test"
    ENV["PATH"] = "#{@dir}:#{ENV["PATH"]}"
  end

  teardown do
    ENV["BACKUPS_BUCKET"] = @before["BACKUPS_BUCKET"]
    ENV["PATH"] = @before["PATH"]
    FileUtils.rm_rf(@dir)
  end

  # Stands in for Litestream: "restores" by copying a file to the path after -o.
  def fake_litestream(ids: nil, says: nil)
    if ids
      db = SQLite3::Database.new(File.join(@dir, "backup.sqlite3"))
      db.execute("CREATE TABLE backup_checks (id INTEGER)")
      ids.each { |id| db.execute("INSERT INTO backup_checks VALUES (?)", [ id ]) }
      db.close
    end
    script = says ? "echo '#{says}'; exit 1" : "while [ \"$1\" != -o ]; do shift; done; cp '#{@dir}/backup.sqlite3' \"$2\""
    File.write(File.join(@dir, "litestream"), "#!/bin/sh\n#{script}\n")
    File.chmod(0o755, File.join(@dir, "litestream"))
  end

  test "passes when the backup has the check's own row" do
    check = BackupCheck.start!
    fake_litestream(ids: [ check.id ])
    check.run!(tries: 1, wait: 0)
    assert check.finished_at
    assert_nil check.problem
    assert_nil BackupCheck.failing
  end

  test "fails when the backup is out of date or can't be restored" do
    check = BackupCheck.start!
    fake_litestream(ids: [ check.id - 1 ])
    check.run!(tries: 2, wait: 0)
    assert_equal "The backup is out of date", check.problem
    assert_equal check, BackupCheck.failing

    fake_litestream(says: "access denied")
    check = BackupCheck.start!
    check.run!(tries: 1, wait: 0)
    assert_match(/access denied/, check.problem)

    File.delete(File.join(@dir, "litestream"))
    ENV["PATH"] = @dir
    check.run!(tries: 1, wait: 0)
    assert_match(/No such file/, check.problem)
  end

  test "runs once a day, and an hour after trouble" do
    assert BackupCheck.due?
    check = BackupCheck.start!
    assert_not BackupCheck.due?
    travel(2.hours) { assert BackupCheck.due? }
    check.update!(finished_at: Time.current)
    travel(2.hours) { assert_not BackupCheck.due? }
    travel(25.hours) { assert BackupCheck.due? }
    check.update!(problem: "Oops")
    travel(2.hours) { assert BackupCheck.due? }
  end

  test "a check that never finished counts as failed until the next one passes" do
    BackupCheck.start!
    assert_nil BackupCheck.failing
    check = BackupCheck.start!
    assert BackupCheck.failing
    fake_litestream(ids: [ check.id ])
    check.run!(tries: 1, wait: 0)
    assert_nil BackupCheck.failing
  end
end
