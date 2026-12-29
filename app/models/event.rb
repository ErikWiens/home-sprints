# One line of a story's history. Values are stored as readable text, so the
# history still makes sense after an epic is renamed or a sprint is removed.
class Event < ApplicationRecord
  belongs_to :story
  belongs_to :user, optional: true
end
