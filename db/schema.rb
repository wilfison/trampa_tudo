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

ActiveRecord::Schema[8.1].define(version: 2026_11_29_150000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "unaccent"

  create_table "audit_events", force: :cascade do |t|
    t.bigint "actor_id"
    t.string "action", null: false
    t.string "subject_type"
    t.bigint "subject_id"
    t.string "subject_label"
    t.jsonb "metadata", default: {}, null: false
    t.string "ip_address"
    t.datetime "created_at", null: false
    t.index ["action"], name: "index_audit_events_on_action"
    t.index ["actor_id"], name: "index_audit_events_on_actor_id"
    t.index ["created_at"], name: "index_audit_events_on_created_at"
    t.index ["subject_type", "subject_id"], name: "index_audit_events_on_subject_type_and_subject_id"
  end

  create_table "categories", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.integer "position", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_categories_on_lower_name", unique: true
    t.index ["slug"], name: "index_categories_on_slug", unique: true
  end

  create_table "identities", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "provider", null: false
    t.string "uid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "uid"], name: "index_identities_on_provider_and_uid", unique: true
    t.index ["user_id", "provider"], name: "index_identities_on_user_id_and_provider", unique: true
  end

  create_table "job_applications", force: :cascade do |t|
    t.bigint "job_posting_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "contact_attempts_count", default: 0, null: false
    t.datetime "last_contact_attempt_at"
    t.index ["job_posting_id", "user_id"], name: "index_job_applications_on_job_posting_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_job_applications_on_user_id"
  end

  create_table "job_postings", force: :cascade do |t|
    t.string "title", null: false
    t.text "description", null: false
    t.bigint "user_id", null: false
    t.bigint "locality_id", null: false
    t.string "employment_type", null: false
    t.string "work_mode", default: "presencial", null: false
    t.string "salary"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "job_applications_count", default: 0, null: false
    t.date "deadline_on", null: false
    t.datetime "closed_at"
    t.bigint "category_id", null: false
    t.tsvector "search_vector"
    t.boolean "closed_by_admin", default: false, null: false
    t.date "deadline_reminded_for"
    t.date "closure_notified_for"
    t.date "expiration_notified_for"
    t.string "moderation_reason"
    t.text "moderation_note"
    t.index ["category_id"], name: "index_job_postings_on_category_id"
    t.index ["created_at"], name: "index_job_postings_on_created_at"
    t.index ["deadline_on"], name: "index_job_postings_on_deadline_on_open", where: "(closed_at IS NULL)"
    t.index ["employment_type"], name: "index_job_postings_on_employment_type"
    t.index ["locality_id"], name: "index_job_postings_on_locality_id"
    t.index ["search_vector"], name: "index_job_postings_on_search_vector", using: :gin
    t.index ["user_id"], name: "index_job_postings_on_user_id"
    t.index ["work_mode"], name: "index_job_postings_on_work_mode"
  end

  create_table "localities", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "municipality_id", null: false
    t.integer "position", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "municipality_id, lower((name)::text)", name: "index_localities_on_municipality_id_and_lower_name", unique: true
  end

  create_table "municipalities", force: :cascade do |t|
    t.string "name", null: false
    t.string "state", limit: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text), state", name: "index_municipalities_on_lower_name_and_state", unique: true
  end

  create_table "push_subscriptions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "session_id", null: false
    t.text "endpoint", null: false
    t.string "p256dh_key", null: false
    t.string "auth_key", null: false
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["endpoint"], name: "index_push_subscriptions_on_endpoint", unique: true
    t.index ["session_id"], name: "index_push_subscriptions_on_session_id"
    t.index ["user_id"], name: "index_push_subscriptions_on_user_id"
  end

  create_table "reports", force: :cascade do |t|
    t.bigint "job_posting_id", null: false
    t.bigint "user_id", null: false
    t.string "reason", null: false
    t.text "details"
    t.string "status", default: "pending", null: false
    t.datetime "reviewed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["job_posting_id", "user_id"], name: "index_reports_on_job_posting_id_and_user_id", unique: true
    t.index ["status", "job_posting_id"], name: "index_reports_on_status_and_job_posting_id"
    t.index ["user_id"], name: "index_reports_on_user_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["updated_at"], name: "index_sessions_on_updated_at"
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "solid_errors", force: :cascade do |t|
    t.text "exception_class", null: false
    t.text "message", null: false
    t.text "severity", null: false
    t.text "source"
    t.datetime "resolved_at"
    t.string "fingerprint", limit: 64, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["fingerprint"], name: "index_solid_errors_on_fingerprint", unique: true
    t.index ["resolved_at"], name: "index_solid_errors_on_resolved_at"
  end

  create_table "solid_errors_occurrences", force: :cascade do |t|
    t.bigint "error_id", null: false
    t.text "backtrace"
    t.json "context"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["error_id"], name: "index_solid_errors_occurrences_on_error_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "password_digest"
    t.string "phone"
    t.bigint "locality_id", null: false
    t.text "bio"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "email_verified_at"
    t.string "email_verification_code_digest"
    t.datetime "email_verification_code_sent_at"
    t.integer "email_verification_attempts", default: 0, null: false
    t.boolean "admin", default: false, null: false
    t.datetime "suspended_at"
    t.datetime "terms_accepted_at"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["locality_id"], name: "index_users_on_locality_id"
  end

  add_foreign_key "audit_events", "users", column: "actor_id", on_delete: :nullify
  add_foreign_key "identities", "users"
  add_foreign_key "job_applications", "job_postings"
  add_foreign_key "job_applications", "users"
  add_foreign_key "job_postings", "categories"
  add_foreign_key "job_postings", "localities"
  add_foreign_key "job_postings", "users"
  add_foreign_key "localities", "municipalities"
  add_foreign_key "push_subscriptions", "sessions", on_delete: :cascade
  add_foreign_key "push_subscriptions", "users", on_delete: :cascade
  add_foreign_key "reports", "job_postings"
  add_foreign_key "reports", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "solid_errors_occurrences", "solid_errors", column: "error_id"
  add_foreign_key "users", "localities"
end
