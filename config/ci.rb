# Run using bin/ci

CI.run do
  step "Setup", "bin/setup --skip-server"

  step "Style: Ruby", "bin/rubocop"

  step "Security: Gem audit", "bin/bundler-audit"
  step "Security: Importmap vulnerability audit", "bin/importmap audit"
  step "Security: Brakeman code analysis", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"
  step "Tests: Rails", "bin/rails test"
  # Loads the sample data into a throwaway database.
  step "Tests: Sample data", "rm -f tmp/ci.sqlite3* && RAILS_ENV=development DATABASE_URL=sqlite3:tmp/ci.sqlite3 bin/rails db:prepare"
end
