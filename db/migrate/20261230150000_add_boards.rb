# Adds boards, and puts everything that already exists on one shared board, Home.
class AddBoards < ActiveRecord::Migration[8.1]
  def up
    create_table :boards do |t|
      t.string :name, null: false
      t.boolean :home, null: false, default: false
      t.boolean :archived, null: false, default: false
      t.integer :sprint_length_days, null: false, default: 7
      t.references :creator, foreign_key: { to_table: :users }
      t.timestamps
    end
    add_index :boards, :home, unique: true, where: "home = 1", name: "index_boards_one_home"

    create_table :memberships do |t|
      t.references :board, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.timestamps
      t.index %i[board_id user_id], unique: true
    end

    execute <<~SQL
      INSERT INTO boards (name, home, sprint_length_days, created_at, updated_at)
      VALUES ('Home', 1, COALESCE((SELECT sprint_length_days FROM settings ORDER BY id LIMIT 1), 7), CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
    SQL
    execute <<~SQL
      INSERT INTO memberships (board_id, user_id, created_at, updated_at)
      SELECT boards.id, users.id, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP FROM boards CROSS JOIN users
    SQL

    %i[epics sprints stories].each do |table|
      add_reference table, :board, foreign_key: true
      execute "UPDATE #{table} SET board_id = (SELECT id FROM boards WHERE home = 1)"
      change_column_null table, :board_id, false
    end

    remove_index :epics, :name
    add_index :epics, %i[board_id name], unique: true
    remove_index :sprints, :number
    add_index :sprints, %i[board_id number], unique: true
    remove_index :sprints, name: "index_sprints_one_active"
    # The database itself guarantees that a board has only one active sprint.
    add_index :sprints, :board_id, unique: true, where: "state = 1", name: "index_sprints_one_active_per_board"

    drop_table :settings
  end

  def down = raise(ActiveRecord::IrreversibleMigration, "Restore a backup of the database instead")
end
