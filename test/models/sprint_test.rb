require "test_helper"

class SprintTest < ActiveSupport::TestCase
  setup do
    @one = boards(:home).start_next_sprint!(closing: nil)
    @two = boards(:home).add_sprint!
  end

  test "starting carries unfinished stories to the top with their status and points" do
    done = boards(:home).stories.create!(title: "Done", sprint: @one, points: 3, status: :done)
    waiting = boards(:home).stories.create!(title: "Waiting", sprint: @one, points: 5, status: :waiting)
    planned = boards(:home).stories.create!(title: "Planned", sprint: @two)

    started = boards(:home).start_next_sprint!(closing: @one, goal: " Go ")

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
    assert_equal 2, boards(:home).start_next_sprint!(closing: @one).number
  end

  test "starting from an out-of-date page does nothing" do
    boards(:home).start_next_sprint!(closing: @one)
    assert_raises(Sprint::AlreadyStarted) { boards(:home).start_next_sprint!(closing: @one) }
    assert_equal @two, boards(:home).current_sprint
    assert_equal 2, Sprint.count
  end

  test "the database refuses two active sprints" do
    assert_raises(ActiveRecord::RecordNotUnique) { @two.update!(state: :active) }
  end

  test "a new length applies from the next sprint and overdue sprints stay active" do
    boards(:home).update!(sprint_length_days: 14)
    assert_equal 7, @one.reload.length_days
    travel 8.days do
      assert_equal 2, @one.days_overdue
      assert_equal @one, boards(:home).current_sprint
      assert_equal 14, boards(:home).start_next_sprint!(closing: @one).length_days
      assert_equal 0, boards(:home).current_sprint.days_overdue
    end
  end

  test "removing a future sprint puts its stories on top of the backlog" do
    old = boards(:home).stories.create!(title: "Old")
    planned = boards(:home).stories.create!(title: "Planned", sprint: @two)
    @two.remove!
    assert_equal [ planned, old ], boards(:home).backlog.to_a
    assert_raises(ActiveRecord::RecordNotDestroyed) { @one.remove! }
  end
end
