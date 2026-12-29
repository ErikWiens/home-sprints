require "test_helper"

class SprintTest < ActiveSupport::TestCase
  setup do
    @one = Sprint.start_next!(closing: nil)
    @two = Sprint.add!
  end

  test "starting carries unfinished stories to the top with their status and points" do
    done = Story.create!(title: "Done", sprint: @one, points: 3, status: :done)
    waiting = Story.create!(title: "Waiting", sprint: @one, points: 5, status: :waiting)
    planned = Story.create!(title: "Planned", sprint: @two)

    started = Sprint.start_next!(closing: @one, goal: " Go ")

    assert_equal @two, started
    assert started.active?
    assert_equal "Go", started.goal
    assert_equal [ waiting, planned ], started.reload.stories.to_a
    waiting.reload
    assert waiting.waiting?
    assert_equal [ 5, 1 ], [ waiting.points, waiting.carried_count ]
    assert_equal [ "carried", "Sprint 1", "Sprint 2" ], waiting.events.first.values_at(:kind, :from_value, :to_value)
    assert @one.reload.closed?
    assert_equal [ done ], @one.stories.to_a
  end

  test "creates the next sprint when none is planned" do
    @two.remove!
    assert_equal 2, Sprint.start_next!(closing: @one).number
  end

  test "starting from an out-of-date page does nothing" do
    Sprint.start_next!(closing: @one)
    assert_raises(Sprint::AlreadyStarted) { Sprint.start_next!(closing: @one) }
    assert_equal @two, Sprint.current
    assert_equal 2, Sprint.count
  end

  test "the database refuses two active sprints" do
    assert_raises(ActiveRecord::RecordNotUnique) { @two.update!(state: :active) }
  end

  test "a new length applies from the next sprint and overdue sprints stay active" do
    Setting.current.update!(sprint_length_days: 14)
    assert_equal 7, @one.reload.length_days
    travel 8.days do
      assert_equal 2, @one.days_overdue
      assert_equal @one, Sprint.current
      assert_equal 14, Sprint.start_next!(closing: @one).length_days
      assert_equal 0, Sprint.current.days_overdue
    end
  end

  test "removing a future sprint puts its stories on top of the backlog" do
    old = Story.create!(title: "Old")
    planned = Story.create!(title: "Planned", sprint: @two)
    @two.remove!
    assert_equal [ planned, old ], Story.backlog.to_a
    assert_raises(ActiveRecord::RecordNotDestroyed) { @one.remove! }
  end
end
