require "test_helper"

class FilesTest < ActionDispatch::IntegrationTest
  setup do
    @home = boards(:home)
    @story = @home.stories.create!(title: "Tap")
  end

  test "adding files and opening them" do
    sign_in_as users(:alex)
    post story_files_path(@story), params: { files: [ png, pdf("Quote & co.pdf") ] }
    assert_equal "2 files added", flash[:notice]
    image, quote = @story.files.to_a
    get story_path(@story) # shows the "added" message, which would change the first ETag

    get file_path(image)
    assert_response :success
    assert_equal UploadTestHelper::PNG, response.body.b
    assert_equal [ "image/png", "max-age=0, private, must-revalidate", "nosniff" ],
      response.headers.values_at("Content-Type", "Cache-Control", "X-Content-Type-Options")
    get file_path(image), headers: { "If-None-Match" => response.headers["ETag"] }
    assert_response :not_modified

    get file_path(quote)
    assert_equal "application/pdf", response.headers["Content-Type"]
    assert_match(/\Ainline/, response.headers["Content-Disposition"])
    get story_path(@story)
    assert_select ".thumb", 2
    assert_select ".pdf span", "Quote & co.pdf"
    get board_backlog_path(@home)
    assert_select ".meta span", "2 files"
  end

  test "goes by what a file really is" do
    sign_in_as users(:alex)
    page = "<!DOCTYPE html><html><script>alert(1)</script></html>"
    svg = '<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>'
    [ upload("photo.png", page, "image/png"), upload("quote.pdf", svg, "application/pdf"), upload("a.svg", svg, "image/svg+xml"),
      upload("empty.jpg", "", "image/jpeg") ].each do |bad|
      post story_files_path(@story), params: { files: [ bad ] }
      assert_match(/isn't a JPG/, flash[:alert], bad.original_filename)
    end
    assert_equal 0, StoryFile.count + ActiveStorage::Blob.count

    post story_files_path(@story), params: { files: [ upload("really-a-pdf.png", UploadTestHelper::PDF, "text/html") ] }
    assert_equal "application/pdf", @story.files.sole.content_type
  end

  test "limits on size and number" do
    sign_in_as users(:alex)
    big = UploadTestHelper::PDF + ("0" * StoryFile::MAX_SIZE)
    post story_files_path(@story), params: { files: [ upload("big.pdf", big), png ] }
    assert_equal "big.pdf is over 25 MB", flash[:alert]
    assert_equal [ "photo.png" ], @story.files.map { |f| f.filename.to_s }

    post story_files_path(@story), params: { files: Array.new(11) { png } }
    assert_equal 11, @story.files.reload.count
    assert_match(/Only 10/, flash[:alert])

    post story_files_path(@story), params: { files: [ "not a file" ] }
    assert_equal "Choose a file first", flash[:alert]
  end

  test "a comment can be just a file" do
    sign_in_as users(:sam)
    post story_comments_path(@story), params: { comment: { body: "" }, files: [ png ] }
    comment = @story.comments.sole
    assert_equal 1, comment.files.count
    get story_path(@story)
    assert_select "article .thumb", 1
    assert_select "#files .thumb", 0

    post story_comments_path(@story), params: { comment: { body: "" } }
    assert_equal 1, @story.comments.count
    post story_comments_path(@story), params: { comment: { body: "Kept" }, files: [ upload("x.txt", "hello") ] }
    assert_equal "Kept", @story.comments.last.body
    assert_match(/Comment added, but x.txt/, flash[:alert])
  end

  test "who can remove and restore" do
    file = attach_to(@story, user: users(:sam))
    comment = @story.comments.create!(user: users(:sam), body: "Hi")
    theirs = attach_to(@story, user: users(:sam), comment: comment, name: "mine.png")

    sign_in_as users(:alex)
    delete file_path(theirs)
    assert_response :forbidden
    delete file_path(file)
    get file_path(file)
    assert_response :not_found
    get story_path(@story)
    assert_select ".removed", /photo.png/
    patch restore_file_path(file)
    assert_nil file.reload.removed_at

    theirs.remove!
    patch restore_file_path(theirs)
    assert_response :forbidden
    get story_path(@story)
    assert_select ".removed", 0
  end

  test "a private board's files stay private" do
    side = Board.create!(name: "Side", creator: users(:alex))
    story = side.stories.create!(title: "Secret")
    file = attach_to(story, user: users(:alex))

    get file_path(file)
    assert_redirected_to new_session_path
    sign_in_as users(:sam)
    get file_path(file)
    assert_response :not_found
    delete file_path(file)
    assert_response :not_found
    patch restore_file_path(file)
    assert_response :not_found
    post story_files_path(story), params: { files: [ png ] }
    assert_response :not_found
    assert_equal [ file ], story.files.to_a

    # Sharing opens the file, and taking the person off closes it again, even
    # for a copy their browser kept.
    side.share_with!(users(:sam))
    get file_path(file)
    assert_response :success
    tag = response.headers["ETag"]
    side.remove!(users(:sam))
    get file_path(file), headers: { "If-None-Match" => tag }
    assert_response :not_found

    story.move_to_board!(@home)
    get file_path(file)
    assert_response :success
  end

  test "Rails' own file addresses are off" do
    blob = attach_to(@story, user: users(:alex)).file.blob
    [ "/rails/active_storage/blobs/redirect/#{blob.signed_id}/photo.png", "/rails/active_storage/blobs/proxy/#{blob.signed_id}/photo.png" ].each do |path|
      get path
      assert_response :not_found
    end
    post "/rails/active_storage/direct_uploads"
    assert_response :not_found
  end
end
