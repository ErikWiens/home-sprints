class CreateStoryFiles < ActiveRecord::Migration[8.1]
  def change
    # Rows outlive their story or comment for 30 days, so those two columns have
    # no foreign key.
    create_table :story_files do |t|
      t.references :story, null: false
      t.references :comment
      t.references :user, null: false, foreign_key: true
      t.datetime :removed_at, index: true
      t.timestamps
    end
  end
end
