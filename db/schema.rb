# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_30_150000) do
  create_table "boards", force: :cascade do |t|
    t.string "name", null: false
    t.boolean "home", default: false, null: false
    t.boolean "archived", default: false, null: false
    t.integer "sprint_length_days", default: 7, null: false
    t.integer "creator_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_boards_on_creator_id"
    t.index ["home"], name: "index_boards_one_home", unique: true, where: "home = 1"
  end

  create_table "comments", force: :cascade do |t|
    t.integer "story_id", null: false
    t.integer "user_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["story_id"], name: "index_comments_on_story_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "epics", force: :cascade do |t|
    t.string "name", null: false
    t.string "color", null: false
    t.text "description"
    t.boolean "archived", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "board_id", null: false
    t.index ["board_id", "name"], name: "index_epics_on_board_id_and_name", unique: true
    t.index ["board_id"], name: "index_epics_on_board_id"
  end

  create_table "events", force: :cascade do |t|
    t.integer "story_id", null: false
    t.integer "user_id"
    t.string "kind", null: false
    t.string "from_value"
    t.string "to_value"
    t.datetime "created_at", null: false
    t.index ["story_id"], name: "index_events_on_story_id"
    t.index ["user_id"], name: "index_events_on_user_id"
  end

  create_table "memberships", force: :cascade do |t|
    t.integer "board_id", null: false
    t.integer "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["board_id", "user_id"], name: "index_memberships_on_board_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_memberships_on_user_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "sprints", force: :cascade do |t|
    t.integer "number", null: false
    t.integer "state", default: 0, null: false
    t.string "goal"
    t.date "starts_on"
    t.integer "length_days"
    t.date "closed_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "board_id", null: false
    t.index ["board_id", "number"], name: "index_sprints_on_board_id_and_number", unique: true
    t.index ["board_id"], name: "index_sprints_on_board_id"
    t.index ["board_id"], name: "index_sprints_one_active_per_board", unique: true, where: "state = 1"
  end

  create_table "stories", force: :cascade do |t|
    t.string "title", null: false
    t.text "description"
    t.integer "status", default: 0, null: false
    t.integer "points"
    t.integer "position", default: 0, null: false
    t.integer "carried_count", default: 0, null: false
    t.datetime "completed_at"
    t.integer "sprint_id"
    t.integer "epic_id"
    t.integer "owner_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "board_id", null: false
    t.index ["board_id"], name: "index_stories_on_board_id"
    t.index ["epic_id"], name: "index_stories_on_epic_id"
    t.index ["owner_id"], name: "index_stories_on_owner_id"
    t.index ["sprint_id"], name: "index_stories_on_sprint_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "boards", "users", column: "creator_id"
  add_foreign_key "comments", "stories"
  add_foreign_key "comments", "users"
  add_foreign_key "epics", "boards"
  add_foreign_key "events", "stories"
  add_foreign_key "events", "users"
  add_foreign_key "memberships", "boards"
  add_foreign_key "memberships", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "sprints", "boards"
  add_foreign_key "stories", "boards"
  add_foreign_key "stories", "epics"
  add_foreign_key "stories", "sprints"
  add_foreign_key "stories", "users", column: "owner_id"
end
