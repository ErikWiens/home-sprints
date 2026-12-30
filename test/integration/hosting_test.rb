require "test_helper"

class HostingTest < ActionDispatch::IntegrationTest
  teardown { %w[BACKUPS_BUCKET FLY_APP_NAME].each { |name| ENV.delete(name) } }

  test "a failed backup check shows a warning, but only online" do
    BackupCheck.create!(finished_at: Time.current, problem: "access denied")
    sign_in_as users(:alex)
    get root_path
    assert_select ".warning", 0

    ENV["BACKUPS_BUCKET"] = "test"
    get root_path
    assert_select ".warning", /backup check failed/
    assert_no_match(/access denied/, response.body)
    sign_out
    get new_session_path
    assert_select ".warning", 0
  end

  test "opening a sprint starts the daily check" do
    sign_in_as users(:alex)
    assert_no_enqueued_jobs(only: BackupCheckJob) { get root_path }
    ENV["BACKUPS_BUCKET"] = "test"
    assert_enqueued_jobs(1, only: BackupCheckJob) { 2.times { get root_path } }
  end

  test "sign-ins use the visitor's address from Fly.io, and only there" do
    sign_in = -> { post session_path, params: { email_address: users(:alex).email_address, password: "test-password" }, headers: { "Fly-Client-IP" => "203.0.113.9" } }
    sign_in.call
    assert_equal "127.0.0.1", Session.last.ip_address
    ENV["FLY_APP_NAME"] = "test"
    sign_in.call
    assert_equal "203.0.113.9", Session.last.ip_address
  end
end
