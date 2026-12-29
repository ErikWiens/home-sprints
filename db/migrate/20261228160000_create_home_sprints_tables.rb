class CreateHomeSprintsTables < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :name, :string, null: false

    create_table :settings do |t|
      t.integer :sprint_length_days, null: false, default: 7
      t.timestamps
    end

    create_table :epics do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :color, null: false
      t.text :description
      t.boolean :archived, null: false, default: false
      t.timestamps
    end

    create_table :sprints do |t|
      t.integer :number, null: false, index: { unique: true }
      t.integer :state, null: false, default: 0
      t.string :goal
      t.date :starts_on
      t.integer :length_days
      t.date :closed_on
      t.timestamps
    end
    # The database itself guarantees that only one sprint is active.
    add_index :sprints, :state, unique: true, where: "state = 1", name: "index_sprints_one_active"

    create_table :stories do |t|
      t.string :title, null: false
      t.text :description
      t.integer :status, null: false, default: 0
      t.integer :points
      t.integer :position, null: false, default: 0
      t.integer :carried_count, null: false, default: 0
      t.datetime :completed_at
      t.references :sprint, foreign_key: true
      t.references :epic, foreign_key: true
      t.references :owner, foreign_key: { to_table: :users }
      t.timestamps
    end

    create_table :comments do |t|
      t.references :story, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false
      t.timestamps
    end

    create_table :events do |t|
      t.references :story, null: false, foreign_key: true
      t.references :user, foreign_key: true
      t.string :kind, null: false
      t.string :from_value
      t.string :to_value
      t.datetime :created_at, null: false
    end
  end
end
