class Comment < ApplicationRecord
  belongs_to :story
  belongs_to :user
  has_many :files, -> { kept.order(:id) }, class_name: "StoryFile"

  # A comment can be just files, with no text.
  attr_accessor :only_files
  validates :body, presence: true, unless: :only_files

  before_destroy { files.each(&:remove!) }
end
