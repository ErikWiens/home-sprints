# Home Sprints

A small Jira-style tracker for two people: stories, epics, a backlog, planned sprints and a sprint board.
It has a shared Home board and separate boards for side projects. Rails 8.1, one SQLite file, no other services.

## Run it on your computer

    bundle install
    bin/rails db:prepare
    bin/rails server

Open http://localhost:3000. The first `db:prepare` loads sample data; the sample sign-ins are in `db/seeds.rb`.
`bin/rails db:seed:replant` puts the sample data back **and erases everything else**.

## People

There is no sign-up page. Add each person from the terminal:

    bin/rails users:add
    bin/rails users:password   # when someone is locked out

## Boards

- Home is shared with everyone who can sign in. The app opens there.
- Any other board has its own backlog, epics, sprints and sprint length. Only its creator sees it until they share it.
- "Private" means hidden in the app. Whoever can read the database file can read every board.
- Look records up through the signed-in person (`Current.user.stories`, `Current.user.boards`), never `Story.find`,
  so private boards stay private.

## How sprints work

- Each board has at most one active sprint. The database enforces this.
- The next sprint starts only when someone presses Start. That closes the active sprint and moves its unfinished
  stories to the top of the new one, with their status and points.
- Future sprints have an order but no dates. Dates are set at the start, from the sprint length of the board.
- Only a story in the active sprint can be marked done. Moving a finished story reopens it.
- Status and points can't change once a sprint is closed.

The rules are in `app/models/board.rb`, `app/models/sprint.rb` and `app/models/story.rb`.

## Checks

    bin/ci            # everything below, plus an audit of the gems
    bin/rails test
    bin/rubocop
    bin/brakeman

GitHub runs `bin/ci` on every pull request and on `main`, and checks that the production image builds and starts.
Work on a branch, open a pull request, and merge it once both checks pass.

## Before putting it online

- When you update Ruby, change `.ruby-version` and the Dockerfile together.
- Set `SECRET_KEY_BASE`, and keep `/rails/storage` on a persistent disk. It holds the database.
- Production expects HTTPS in front of the app.
- Set `TIME_ZONE` if it isn't America/New_York.
- Set up backups of the database file.
