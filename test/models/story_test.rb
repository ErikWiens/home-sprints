require "test_helper"

class StoryTest < ActiveSupport::TestCase
  setup { @a, @b, @c = %w[A B C].map { |t| boards(:home).stories.create!(title: t) } }

  test "places stories within and between lists" do
    @c.place!(sprint: nil, before: @a)
    assert_equal [ @c, @a, @b ], boards(:home).backlog.to_a
    @c.place!(sprint: nil, after: @a)
    assert_equal [ @a, @c, @b ], boards(:home).backlog.to_a
    sprint = boards(:home).add_sprint!
    @a.place!(sprint: sprint)
    @b.place!(sprint: sprint, before: @a)
    assert_equal [ @b, @a ], sprint.stories.to_a
    assert_equal [ @c ], boards(:home).backlog.to_a
  end

  test "only the active sprint can hold newly finished stories" do
    assert_not @a.update(status: :done)
    @a.reload.place!(sprint: boards(:home).start_next_sprint!(closing: nil), status: "done")
    assert @a.completed_at
  end

  test "moving a finished story reopens it" do
    sprint = boards(:home).start_next_sprint!(closing: nil)
    @a.place!(sprint: sprint, status: "done")
    @a.place!(sprint: nil)
    assert @a.todo?
    assert_nil @a.completed_at
  end

  test "a closed sprint's record can't be changed, but its stories can be reopened" do
    sprint = boards(:home).start_next_sprint!(closing: nil)
    @a.place!(sprint: sprint, status: "done")
    second = boards(:home).start_next_sprint!(closing: sprint)
    @a = Story.find(@a.id)
    assert_not @a.update(points: 3)
    assert_not @a.reload.update(status: :todo)
    assert @a.reload.update(description: "Notes are fine")
    assert_raises(ActiveRecord::RecordInvalid) { @b.place!(sprint: sprint.reload) }
    @a.place!(sprint: second)
    assert @a.todo?
  end

  test "points must be on the scale" do
    assert_not @a.update(points: 4)
    assert @a.update(points: nil)
  end

  test "records who changed what" do
    Current.session = users(:alex).sessions.create!
    @a.update!(points: 5, owner_id: users(:sam).id)
    assert_equal [ [ "owner", nil, "Sam" ], [ "points", nil, "5" ] ],
      @a.events.where.not(kind: "created").map { |e| e.values_at(:kind, :from_value, :to_value) }.sort
    assert_equal users(:alex), @a.events.first.user
  end
end
