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

ActiveRecord::Schema[8.1].define(version: 2026_03_30_000000) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "points", force: :cascade do |t|
    t.string "address"
    t.datetime "created_at", null: false
    t.text "description"
    t.text "geometry_coordinates"
    t.string "geometry_type", default: "point", null: false
    t.string "intervention_type", default: "operational", null: false
    t.decimal "latitude", precision: 10, scale: 6
    t.decimal "longitude", precision: 10, scale: 6
    t.integer "portfolio_id", null: false
    t.datetime "resolved_at"
    t.string "slug", limit: 21
    t.integer "theme_id", null: false
    t.string "title", limit: 255, null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["created_at"], name: "index_points_on_created_at"
    t.index ["intervention_type"], name: "index_points_on_intervention_type"
    t.index ["latitude", "longitude"], name: "index_points_on_latitude_and_longitude"
    t.index ["portfolio_id", "created_at"], name: "index_points_on_portfolio_id_and_created_at"
    t.index ["portfolio_id"], name: "index_points_on_portfolio_id"
    t.index ["resolved_at"], name: "index_points_on_resolved_at"
    t.index ["slug"], name: "index_points_on_slug", unique: true
    t.index ["theme_id", "created_at"], name: "index_points_on_theme_id_and_created_at"
    t.index ["theme_id"], name: "index_points_on_theme_id"
    t.index ["user_id", "created_at"], name: "index_points_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_points_on_user_id"
    t.check_constraint "geometry_type IN ('point', 'polygon', 'line')", name: "chk_points_geometry_type"
    t.check_constraint "intervention_type IN ('operational', 'planning')"
  end

  create_table "portfolios", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "color", limit: 7
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", limit: 100, null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_portfolios_on_active"
    t.index ["name"], name: "index_portfolios_on_name", unique: true
  end

  create_table "themes", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "color", limit: 7
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", limit: 100, null: false
    t.integer "portfolio_id", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_themes_on_active"
    t.index ["name"], name: "index_themes_on_name", unique: true
    t.index ["portfolio_id"], name: "index_themes_on_portfolio_id"
  end

  create_table "users", force: :cascade do |t|
    t.boolean "admin", default: false, null: false
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "invitation_accepted_at"
    t.datetime "invitation_created_at"
    t.integer "invitation_limit"
    t.datetime "invitation_sent_at"
    t.string "invitation_token"
    t.integer "invitations_count", default: 0
    t.integer "invited_by_id"
    t.string "invited_by_type"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.datetime "updated_at", null: false
    t.index ["admin"], name: "index_users_on_admin"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["invitation_token"], name: "index_users_on_invitation_token", unique: true
    t.index ["invited_by_id"], name: "index_users_on_invited_by_id"
    t.index ["invited_by_type", "invited_by_id"], name: "index_users_on_invited_by"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "points", "portfolios"
  add_foreign_key "points", "themes"
  add_foreign_key "points", "users"
  add_foreign_key "themes", "portfolios"
end
