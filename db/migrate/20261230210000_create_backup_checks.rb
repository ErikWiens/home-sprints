class CreateBackupChecks < ActiveRecord::Migration[8.1]
  def change
    create_table :backup_checks do |t|
      t.datetime :finished_at
      t.text :problem
      t.datetime :created_at, null: false
    end
  end
end
