require "test_helper"

class BoardsTest < ActionDispatch::IntegrationTest
  setup do
    @home = boards(:home)
    @side = Board.create!(name: "Secret podcast", creator: users(:alex))
    @epic = @side.epics.create!(name: "Launch")
    @sprint = @side.start_next_sprint!(closing: nil)
    @future = @side.add_sprint!
    @story = @side.stories.create!(title: "Record pilot", sprint: @sprint, epic: @epic)
    @comment = @story.comments.create!(user: users(:alex), body: "Mic ordered")
  end

  test "someone else can't open or change anything on a private board" do
    sign_in_as users(:sam)
    chores = @home.stories.create!(title: "Chores")
    before = snapshot

    [ board_path(@side), board_sprint_path(@side), board_backlog_path(@side), board_sprints_path(@side), board_epics_path(@side),
      epic_path(@epic), story_path(@story) ].each { |path| refused(:get, path) }

    refused :patch, board_path(@side), board: { name: "Mine" }
    refused :post, board_sprints_path(@side)
    refused :post, start_board_sprints_path(@side), closing: @sprint.id
    refused :post, board_epics_path(@side), epic: { name: "X" }
    refused :post, board_stories_path(@side), story: { title: "X" }
    refused :post, board_memberships_path(@side), user_id: users(:sam).id
    refused :delete, board_membership_path(@side, users(:alex))
    refused :patch, sprint_path(@future), sprint: { goal: "X" }
    refused :delete, sprint_path(@future)
    refused :patch, epic_path(@epic), epic: { name: "X" }
    refused :patch, story_path(@story), story: { title: "X" }
    refused :patch, move_story_path(@story), to: "list:backlog"
    refused :patch, transfer_story_path(@story), board: @home.id
    refused :delete, story_path(@story)
    refused :post, story_comments_path(@story), comment: { body: "X" }
    refused :delete, story_comment_path(@story, @comment)

    # Reaching in from a story they are allowed to change.
    refused :patch, move_story_path(chores), to: "list:#{@sprint.id}"
    refused :patch, move_story_path(chores), to: "after:#{@story.id}"
    refused :patch, transfer_story_path(chores), board: @side.id
    patch story_path(chores), params: { story: { epic_id: @epic.id } }
    post board_stories_path(@home), params: { story: { title: "X", sprint_id: @sprint.id } }

    assert_equal before, snapshot
  end

  test "a private board isn't mentioned to anyone else" do
    sign_in_as users(:sam)
    [ root_path, boards_path, board_path(@home), board_backlog_path(@home), board_epics_path(@home),
      story_path(@home.stories.create!(title: "Chores")) ].each do |path|
      get path
      assert_response :success
      assert_no_match(/Secret podcast|Launch|Record pilot/, response.body)
    end
  end

  test "sharing, then stopping" do
    sign_in_as users(:alex)
    post board_memberships_path(@side), params: { user_id: users(:sam).id }
    sign_in_as users(:sam)
    get story_path(@story)
    assert_response :success
    post board_memberships_path(@side), params: { user_id: users(:sam).id }
    assert_response :forbidden
    delete board_membership_path(@side, users(:alex))
    assert_response :forbidden

    sign_in_as users(:alex)
    delete board_membership_path(@side, users(:sam))
    sign_in_as users(:sam)
    refused :get, story_path(@story)
  end

  test "someone can leave a board shared with them" do
    @side.share_with!(users(:sam))
    sign_in_as users(:sam)
    delete board_membership_path(@side, users(:sam))
    assert_redirected_to boards_path
    refused :get, board_path(@side)
  end

  test "making, using and archiving a board" do
    sign_in_as users(:sam)
    post boards_path, params: { board: { name: "Quilts" } }
    quilts = Board.find_by!(name: "Quilts")
    assert_redirected_to board_backlog_path(quilts)
    post board_stories_path(quilts), params: { story: { title: "Pick fabric" } }
    post start_board_sprints_path(quilts)
    assert_redirected_to board_sprint_path(quilts)
    [ board_sprint_path(quilts), board_backlog_path(quilts), board_sprints_path(quilts), board_epics_path(quilts), board_path(quilts) ].each do |path|
      get path
      assert_response :success, path
    end

    patch board_path(quilts), params: { board: { archived: true } }
    get root_path
    assert_select ".menu b", text: "Quilts", count: 0
    get boards_path
    assert_select ".title", "Quilts"

    patch board_path(@home), params: { board: { archived: true } }
    assert_not @home.reload.archived?
  end

  test "moving a story to another board from its page" do
    sign_in_as users(:alex)
    patch transfer_story_path(@story), params: { board: @home.id }
    assert_equal [ @story ], @home.backlog.to_a
    sign_in_as users(:sam)
    get story_path(@story)
    assert_select ".events", /moved it to another board/
    assert_no_match(/Secret podcast/, response.body)
  end

  private
    def refused(verb, path, params = {})
      public_send(verb, path, params: params)
      assert_response :not_found, "#{verb} #{path}"
    end

    def snapshot
      [ Board, Membership, Epic, Sprint, Story, Comment ].map { |model| model.order(:id).map(&:attributes) }
    end
end
