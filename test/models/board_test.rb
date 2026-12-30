require "test_helper"

class BoardTest < ActiveSupport::TestCase
  setup do
    @home = boards(:home)
    @side = Board.create!(name: "Podcast", creator: users(:alex))
  end

  test "Home is shared with everyone, including people added later" do
    pat = User.create!(name: "Pat", email_address: "pat@example.com", password: "a-long-password")
    assert_includes @home.users, pat
    assert_equal [ users(:alex) ], @side.users.to_a
    assert_not @home.update(archived: true)
    assert_raises(ActiveRecord::RecordNotDestroyed) { @home.remove!(pat) }
    assert_raises(ActiveRecord::RecordNotUnique) { Board.create!(name: "Other", home: true) }
  end

  test "each board runs its own sprints" do
    @side.update!(sprint_length_days: 14)
    home_sprint = @home.start_next_sprint!(closing: nil)
    side_sprint = @side.start_next_sprint!(closing: nil)
    left = @home.stories.create!(title: "Left over", sprint: home_sprint)
    assert_equal [ 1, 1 ], [ home_sprint.number, side_sprint.number ]
    assert_equal [ 7, 14 ], [ home_sprint.length_days, side_sprint.length_days ]

    @side.start_next_sprint!(closing: side_sprint)
    assert home_sprint.reload.active?
    assert_equal home_sprint, left.reload.sprint
  end

  test "a story can't use another board's sprint, epic or people" do
    story = @side.stories.create!(title: "Record")
    assert_not story.update(sprint: @home.add_sprint!)
    assert_not story.reload.update(epic: @home.epics.create!(name: "Kitchen"))
    assert_not story.reload.update(owner: users(:sam))
    assert story.reload.update(owner: users(:alex))
  end

  test "list order is kept apart between boards" do
    a, b = %w[A B].map { |t| @home.stories.create!(title: t) }
    c = @side.stories.create!(title: "C")
    b.place!(sprint: nil, before: a)
    assert_equal [ b, a ], @home.backlog.to_a
    assert_equal [ c ], @side.backlog.to_a
  end

  test "moving a story to another board" do
    sprint = @home.start_next_sprint!(closing: nil)
    waiting = @side.stories.create!(title: "Already there")
    story = @home.stories.create!(title: "Move me", points: 5, sprint: sprint, epic: @home.epics.create!(name: "Kitchen"),
                                  owner: users(:sam), status: :done)
    story.comments.create!(user: users(:sam), body: "Note")
    story.move_to_board!(@side)
    story.reload
    assert_equal [ story, waiting ], @side.backlog.to_a
    assert_equal [ 5, nil, nil, nil, "todo", 1 ],
      [ story.points, story.epic, story.owner, story.completed_at, story.status, story.comments.count ]
    assert_no_match(/Podcast|Home/, story.events.where(kind: "board").first.attributes.to_s)
  end

  test "a story finished in a closed sprint stays on its board" do
    sprint = @home.start_next_sprint!(closing: nil)
    story = @home.stories.create!(title: "Done", sprint: sprint, status: :done)
    @home.start_next_sprint!(closing: sprint)
    assert_raises(ActiveRecord::RecordInvalid) { Story.find(story.id).move_to_board!(@side) }
    assert_equal @home, story.reload.board
  end

  test "someone taken off a board loses only their unfinished stories" do
    @side.share_with!(users(:sam))
    sprint = @side.start_next_sprint!(closing: nil)
    done = @side.stories.create!(title: "Done", sprint: sprint, status: :done, owner: users(:sam))
    open = @side.stories.create!(title: "Open", owner: users(:sam))
    @side.remove!(users(:sam))
    assert_equal users(:sam), done.reload.owner
    assert_nil open.reload.owner
    assert_raises(ActiveRecord::RecordNotDestroyed) { @side.remove!(users(:alex)) }
  end
end
