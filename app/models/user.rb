class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :comments
  has_many :memberships
  has_many :boards, through: :memberships

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true
  validates :password, length: { minimum: 10 }, allow_nil: true
  after_create { Board.home.share_with!(self) }

  # Everything below a board is looked up through these, so a private board's
  # contents can't be reached by guessing an address.
  def stories = Story.where(board_id: board_ids)
  def epics = Epic.where(board_id: board_ids)
  def sprints = Sprint.where(board_id: board_ids)
end
