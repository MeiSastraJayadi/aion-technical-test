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

ActiveRecord::Schema[8.1].define(version: 2026_11_28_042233) do
  create_table "content_generation_requests", id: { type: :string, limit: 36 }, force: :cascade do |t|
    t.string "title", limit: 200, null: false
    t.text "description", null: false
    t.string "content_type", null: false
    t.string "status", default: "pending", null: false
    t.string "deduplication_key", null: false
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deduplication_key"], name: "index_content_generation_requests_on_deduplication_key", unique: true, where: "status IN ('pending', 'processing', 'completed')"
    t.index ["status"], name: "index_content_generation_requests_on_status"
  end

  create_table "content_items", id: { type: :string, limit: 36 }, force: :cascade do |t|
    t.string "content_generation_request_id", limit: 36, null: false
    t.string "title", null: false
    t.string "content_type", null: false
    t.text "body", null: false
    t.json "learning_objectives", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["content_generation_request_id"], name: "index_content_items_on_content_generation_request_id", unique: true
  end

  add_foreign_key "content_items", "content_generation_requests"
end
