require "test_helper"

class StoryFileTest < ActiveSupport::TestCase
  setup do
    @story = boards(:home).stories.create!(title: "Tap")
    @file = attach_to(@story, user: users(:alex))
  end

  test "removed files can be restored for 30 days, then are erased" do
    @file.remove!
    key = @file.file.key
    assert_empty @story.files.reload
    travel 29.days do
      StoryFile.erase_expired!
      assert ActiveStorage::Blob.service.exist?(key)
      @file.restore!
      assert_equal [ @file ], @story.files.reload.to_a
      @file.remove!
    end
    travel 60.days do
      StoryFile.erase_expired!
      assert_not StoryFile.exists?(@file.id)
      assert_not ActiveStorage::Blob.service.exist?(key)
      assert_equal 0, ActiveStorage::Blob.count
    end
  end

  test "files that weren't removed are never erased" do
    travel(1.year) { StoryFile.erase_expired! }
    assert StoryFile.exists?(@file.id)
  end

  test "deleting a story keeps its files for 30 days" do
    comment = @story.comments.create!(user: users(:sam), body: "Hi")
    other = attach_to(@story, user: users(:sam), comment: comment)
    @story.destroy!
    assert [ @file, other ].all? { |f| f.reload.removed_at && ActiveStorage::Blob.service.exist?(f.file.key) }
    travel(31.days) { StoryFile.erase_expired! }
    assert_equal 0, StoryFile.count
  end

  test "a file from a deleted comment comes back on the story" do
    comment = @story.comments.create!(user: users(:sam), body: "Hi")
    file = attach_to(@story, user: users(:sam), comment: comment)
    comment.destroy!
    file.reload
    assert file.removed_at
    assert_not file.managed_by?(users(:alex))
    file.restore!
    assert_nil file.comment_id
    assert_includes @story.files.reload, file
  end

  test "history says who added, removed and restored a file" do
    Current.session = users(:sam).sessions.create!
    @file.remove!
    @file.restore!
    assert_equal [ [ "file_restored", "photo.png", users(:sam) ], [ "file_removed", "photo.png", users(:sam) ] ],
      @story.events.first(2).map { |e| [ e.kind, e.to_value, e.user ] }
  end
end
