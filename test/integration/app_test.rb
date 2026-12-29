require "test_helper"

class AppTest < ActionDispatch::IntegrationTest
  setup do
    @sprint = Sprint.start_next!(closing: nil)
    @epic = Epic.create!(name: "Kitchen")
    @story = Story.create!(title: "Fix <tap>", sprint: @sprint, epic: @epic)
    @idea = Story.create!(title: "Paint fence", points: 2)
  end

  test "every page and change needs a sign-in" do
    [ root_path, backlog_path, sprints_path, epics_path, story_path(@story), account_path ].each do |path|
      get path
      assert_redirected_to new_session_path
    end
    patch story_path(@story), params: { story: { points: 5 } }
    assert_redirected_to new_session_path
    assert_nil @story.reload.points
  end

  test "signing in and out" do
    post session_path, params: { email_address: "alex@example.com", password: "wrong" }
    assert_redirected_to new_session_path
    post session_path, params: { email_address: "Alex@example.com", password: "test-password" }
    assert_redirected_to root_url
    delete session_path
    get root_path
    assert_redirected_to new_session_path
  end

  test "all pages show" do
    sign_in_as users(:alex)
    @story.update!(status: :done)
    Sprint.start_next!(closing: @sprint)
    [ root_path, backlog_path, sprints_path, sprints_path(q: "tap"), epics_path, epic_path(@epic), story_path(@story),
      story_path(@idea), account_path, pwa_manifest_path(format: :json) ].each do |path|
      get path
      assert_response :success, path
    end
    get sprints_path(q: "tap")
    assert_select ".title", text: "Fix <tap>"
  end

  test "shows the first-run page before any sprint" do
    Story.destroy_all
    Sprint.delete_all
    sign_in_as users(:alex)
    get root_path
    assert_select "h1", "No sprint yet"
  end

  test "filters the backlog" do
    sign_in_as users(:alex)
    get backlog_path(unpointed: 1)
    assert_select ".row .title", { count: 1, text: "Fix <tap>" }
    get backlog_path(q: "FENCE")
    assert_select ".row .title", { count: 1, text: "Paint fence" }
    get backlog_path(epic: @epic.id, status: "doing")
    assert_select ".row", 0
  end

  test "moves stories and refuses bad destinations" do
    sign_in_as users(:alex)
    patch move_story_path(@idea), params: { to: "before:#{@story.id}", status: "doing" }
    assert_equal [ @idea, @story ], @sprint.reload.stories.to_a
    assert @idea.reload.doing?
    patch move_story_path(@idea), params: { to: "list:backlog" }
    assert_nil @idea.reload.sprint
    patch move_story_path(@idea), params: { to: "nonsense" }
    assert_response :bad_request
  end

  test "two people starting at once start only one sprint" do
    sign_in_as users(:alex)
    2.times { post start_sprints_path, params: { closing: @sprint.id, goal: "Go" } }
    assert_equal 2, Sprint.count
    assert_equal "The next sprint was already started. Here it is", flash[:alert]
  end

  test "comments belong to their writer" do
    sign_in_as users(:sam)
    post story_comments_path(@story), params: { comment: { body: "<b>Call</b> the plumber" } }
    get story_path(@story)
    assert_select "article", /<b>Call<\/b> the plumber/
    comment = @story.comments.first
    sign_in_as users(:alex)
    delete story_comment_path(@story, comment)
    assert_response :not_found
  end

  test "changing a password needs the current one" do
    sign_in_as users(:alex)
    patch account_path, params: { current_password: "nope", password: "a-longer-password" }
    assert users(:alex).reload.authenticate("test-password")
    patch account_path, params: { current_password: "test-password", password: "a-longer-password" }
    assert users(:alex).reload.authenticate("a-longer-password")
  end
end
