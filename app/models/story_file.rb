# An image or PDF on a story, or on one of its comments. Removing one hides it
# for KEEP_REMOVED, when it can be restored. After that it's erased.
class StoryFile < ApplicationRecord
  TYPES = { "image/jpeg" => "JPG", "image/png" => "PNG", "image/gif" => "GIF",
            "image/webp" => "WebP", "application/pdf" => "PDF" }.freeze
  MAX_SIZE = 25.megabytes
  MAX_COUNT = 10
  KEEP_REMOVED = 30.days

  belongs_to :story, optional: true
  belongs_to :comment, optional: true
  belongs_to :user
  has_one_attached :file, dependent: false

  validates :story, presence: true, on: :create

  scope :kept, -> { where(removed_at: nil) }
  scope :removed, -> { where.not(removed_at: nil) }
  scope :expired, -> { where(removed_at: ..KEEP_REMOVED.ago) }

  delegate :filename, :content_type, :byte_size, :checksum, to: :file

  class << self
    # Splits uploads into the ones we accept and a list of reasons for the rest.
    def check(uploads)
      uploads = Array(uploads).select { |u| u.respond_to?(:tempfile) }
      problems = uploads.size > MAX_COUNT ? [ "Only #{MAX_COUNT} files can be added at a time" ] : []
      good = uploads.first(MAX_COUNT).select do |upload|
        problem = problem_with(upload)
        problems << problem if problem
        problem.nil?
      end
      [ good, problems ]
    end

    # Stores uploads that `check` accepted.
    def add!(uploads, story:, user:, comment: nil)
      uploads.map do |upload|
        blob = ActiveStorage::Blob.create_and_upload!(io: upload.tempfile, filename: upload.original_filename,
                                                      content_type: real_type(upload), identify: false)
        begin
          create!(story: story, comment: comment, user: user, file: blob).tap { |f| f.log("file_added") }
        rescue StandardError
          blob.purge
          raise
        end
      end
    end

    # Counts for a list of stories, as { story id => files }.
    def counts(stories) = kept.where(story_id: stories.map(&:id)).group(:story_id).count

    def erase_expired! = expired.find_each(&:erase!)

    private
      def problem_with(upload)
        if upload.size > MAX_SIZE
          "#{upload.original_filename} is over 25 MB"
        elsif !TYPES.key?(real_type(upload))
          "#{upload.original_filename} isn't a JPG, PNG, GIF, WebP or PDF"
        end
      end

      # Goes by the file's own bytes. Its name and the browser's word don't count.
      def real_type(upload)
        upload.tempfile.rewind
        Marcel::MimeType.for(upload.tempfile)
      ensure
        upload.tempfile.rewind
      end
  end

  def image? = content_type.start_with?("image/")
  def type_label = TYPES[content_type]
  def erased_on = (removed_at + KEEP_REMOVED).to_date

  # Anyone on the board can remove a story's files. A comment's files belong to
  # its writer, who is also the person who added them.
  def managed_by?(person) = comment_id.nil? || user_id == person.id

  def remove!
    return if removed_at
    transaction do
      update!(removed_at: Time.current)
      log("file_removed")
    end
  end

  # If its comment is gone, the file comes back on the story itself.
  def restore!
    transaction do
      update!(removed_at: nil, comment_id: comment&.id)
      log("file_restored")
    end
  end

  def erase!
    file.purge
    destroy!
  end

  def log(kind) = story&.events&.create!(user: Current.user, kind: kind, to_value: filename.to_s)
end
