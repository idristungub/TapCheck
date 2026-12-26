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

ActiveRecord::Schema[8.1].define(version: 2026_12_26_120000) do
  create_table "outlets", force: :cascade do |t|
    t.integer "site_id", null: false
    t.string "name", null: false
    t.string "water", null: false
    t.string "sensor_code"
    t.decimal "last_celsius", precision: 4, scale: 1
    t.datetime "last_checked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["sensor_code"], name: "index_outlets_on_sensor_code", unique: true
    t.index ["site_id", "name"], name: "index_outlets_on_site_id_and_name", unique: true
    t.index ["site_id"], name: "index_outlets_on_site_id"
    t.check_constraint "water IN ('hot', 'cold')", name: "outlets_water"
  end

  create_table "problems", force: :cascade do |t|
    t.integer "outlet_id", null: false
    t.integer "reading_id", null: false
    t.string "repair_note"
    t.integer "repaired_by_id"
    t.datetime "repaired_at"
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["outlet_id", "created_at"], name: "index_problems_on_outlet_id_and_created_at"
    t.index ["outlet_id"], name: "one_open_problem_per_outlet", unique: true, where: "closed_at IS NULL"
    t.index ["reading_id"], name: "index_problems_on_reading_id"
    t.index ["repaired_by_id"], name: "index_problems_on_repaired_by_id"
  end

  create_table "readings", force: :cascade do |t|
    t.integer "outlet_id", null: false
    t.integer "user_id"
    t.decimal "celsius", precision: 4, scale: 1, null: false
    t.datetime "taken_at", null: false
    t.string "external_id"
    t.datetime "created_at", null: false
    t.index ["external_id"], name: "index_readings_on_external_id", unique: true
    t.index ["outlet_id", "taken_at"], name: "index_readings_on_outlet_id_and_taken_at"
    t.index ["user_id"], name: "index_readings_on_user_id"
  end

  create_table "sites", force: :cascade do |t|
    t.string "name", null: false
    t.string "postcode", null: false
    t.string "area"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_sites_on_name", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_users_on_name", unique: true
  end

  add_foreign_key "outlets", "sites"
  add_foreign_key "problems", "outlets"
  add_foreign_key "problems", "readings"
  add_foreign_key "problems", "users", column: "repaired_by_id"
  add_foreign_key "readings", "outlets"
  add_foreign_key "readings", "users"
end
