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

ActiveRecord::Schema[8.1].define(version: 2026_12_31_130000) do
  create_table "active_storage_attachments", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", precision: nil, null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata", size: :medium
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "admin_answers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "answer", size: :medium
    t.integer "answerable_id"
    t.string "answerable_type"
    t.datetime "created_at", precision: nil, null: false
    t.string "file_content_type"
    t.string "file_file_name"
    t.integer "file_file_size"
    t.datetime "file_updated_at", precision: nil
    t.integer "question_id"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["answerable_type", "answerable_id"], name: "index_admin_answers_on_answerable_type_and_answerable_id"
    t.index ["answerable_type"], name: "index_admin_answers_on_answerable_type"
    t.index ["question_id"], name: "index_admin_proposals_answers_on_question_id"
  end

  create_table "admin_debt_notifications", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.integer "notification_type"
    t.date "sent_on"
    t.datetime "updated_at", precision: nil, null: false
    t.integer "user_id"
    t.index ["sent_on"], name: "index_admin_debt_notifications_on_sent_on"
    t.index ["user_id"], name: "index_admin_debt_notifications_on_user_id"
  end

  create_table "admin_editable_blocks", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "admin_page"
    t.text "content", size: :medium
    t.datetime "created_at", precision: nil, null: false
    t.string "group"
    t.string "name"
    t.bigint "ordering"
    t.datetime "updated_at", precision: nil, null: false
    t.string "url"
    t.index ["name"], name: "index_admin_editable_blocks_on_name", unique: true
    t.index ["ordering"], name: "index_admin_editable_blocks_on_ordering"
    t.index ["url"], name: "index_admin_editable_blocks_on_url", unique: true
  end

  create_table "admin_feedbacks", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "body", size: :medium
    t.datetime "created_at", precision: nil, null: false
    t.integer "show_id"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["show_id"], name: "index_admin_feedbacks_on_show_id"
  end

  create_table "admin_maintenance_debts", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "converted_from_staffing_debt", default: false, null: false
    t.datetime "created_at", precision: nil, null: false
    t.date "due_by"
    t.bigint "maintenance_credit_id"
    t.integer "show_id"
    t.integer "state", default: 0
    t.datetime "updated_at", precision: nil, null: false
    t.integer "user_id"
    t.index ["due_by", "state"], name: "index_admin_maintenance_debts_on_due_by_and_state"
    t.index ["maintenance_credit_id"], name: "index_admin_maintenance_debts_on_maintenance_credit_id"
    t.index ["show_id", "converted_from_staffing_debt"], name: "index_admin_maintenance_debts_on_show_and_converted"
    t.index ["user_id", "due_by", "state"], name: "index_maintenance_debts_on_user_date_state"
    t.index ["user_id", "state", "maintenance_credit_id"], name: "index_maintenance_debts_reallocation"
    t.index ["user_id"], name: "index_admin_maintenance_debts_on_user_id"
  end

  create_table "admin_permissions", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "action"
    t.datetime "created_at", precision: nil, null: false
    t.string "subject_class"
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "admin_permissions_groups", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "permission_id"
    t.integer "group_id"
    t.index ["group_id"], name: "index_admin_permissions_groups_on_group_id"
    t.index ["permission_id"], name: "index_admin_permissions_groups_on_permission_id"
  end

  create_table "admin_proposals_call_question_templates", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "name"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["name"], name: "index_admin_proposals_call_question_templates_on_name", unique: true
  end

  create_table "admin_proposals_calls", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "archived"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "editing_deadline", precision: nil
    t.string "name"
    t.datetime "submission_deadline", precision: nil
    t.datetime "updated_at", precision: nil, null: false
    t.index ["archived"], name: "index_admin_proposals_calls_on_archived"
    t.index ["editing_deadline"], name: "index_admin_proposals_calls_on_editing_deadline"
    t.index ["submission_deadline"], name: "index_admin_proposals_calls_on_submission_deadline"
  end

  create_table "admin_proposals_proposals", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "call_id"
    t.datetime "created_at", precision: nil, null: false
    t.boolean "late"
    t.text "proposal_text", size: :medium
    t.text "publicity_text", size: :medium
    t.string "show_title"
    t.bigint "status", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "withdrawn", default: false, null: false
    t.index ["call_id"], name: "index_admin_proposals_proposals_on_call_id"
    t.index ["status"], name: "index_admin_proposals_proposals_on_status"
  end

  create_table "admin_questionnaires_questionnaire_templates", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "name"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["name"], name: "index_admin_questionnaires_questionnaire_templates_on_name", unique: true
  end

  create_table "admin_questionnaires_questionnaires", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.integer "event_id"
    t.string "name"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["event_id"], name: "index_admin_questionnaires_questionnaires_on_event_id"
  end

  create_table "admin_questions", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.text "question_text", size: :medium
    t.integer "questionable_id"
    t.string "questionable_type"
    t.string "response_type"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["questionable_id"], name: "index_admin_questions_on_questionable_id"
    t.index ["questionable_type", "questionable_id"], name: "index_admin_questions_on_questionable_type_and_questionable_id"
    t.index ["questionable_type"], name: "index_admin_questions_on_questionable_type"
  end

  create_table "admin_staffing_debts", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "admin_staffing_job_id"
    t.boolean "converted_from_maintenance_debt", default: false
    t.datetime "created_at", precision: nil, null: false
    t.date "due_by"
    t.integer "show_id"
    t.bigint "state", default: 0, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "user_id"
    t.index ["admin_staffing_job_id"], name: "index_admin_staffing_debts_on_admin_staffing_job_id"
    t.index ["due_by", "state"], name: "index_admin_staffing_debts_on_due_by_and_state"
    t.index ["show_id"], name: "index_admin_staffing_debts_on_show_id"
    t.index ["user_id", "due_by", "state"], name: "index_staffing_debts_on_user_date_state"
    t.index ["user_id", "state", "admin_staffing_job_id"], name: "index_staffing_debts_reallocation"
    t.index ["user_id"], name: "index_admin_staffing_debts_on_user_id"
  end

  create_table "admin_staffing_jobs", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "calendar_sequence", default: 0, null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "name"
    t.datetime "reminder_sent_at"
    t.integer "staffable_id"
    t.string "staffable_type"
    t.datetime "updated_at", precision: nil, null: false
    t.integer "user_id"
    t.index ["reminder_sent_at"], name: "index_admin_staffing_jobs_on_reminder_sent_at"
    t.index ["staffable_type", "staffable_id"], name: "index_admin_staffing_jobs_on_staffable"
    t.index ["staffable_type"], name: "index_admin_staffing_jobs_on_staffable_type"
    t.index ["user_id"], name: "index_admin_staffing_jobs_on_user_id"
  end

  create_table "admin_staffing_templates", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "name"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["name"], name: "index_admin_staffing_templates_on_name", unique: true
  end

  create_table "admin_staffings", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "counts_towards_debt"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "end_time", precision: nil
    t.boolean "reminder_job_executed", default: false
    t.string "scheduled_job_id"
    t.string "show_title"
    t.string "slug"
    t.datetime "start_time", precision: nil
    t.datetime "updated_at", precision: nil, null: false
    t.index ["end_time"], name: "index_admin_staffings_on_end_time"
    t.index ["slug"], name: "index_admin_staffings_on_slug"
    t.index ["start_time"], name: "index_admin_staffings_on_start_time"
  end

  create_table "attachment_tags", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description", size: :medium
    t.string "name"
    t.bigint "ordering"
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_attachment_tags_on_name", unique: true
    t.index ["ordering"], name: "index_attachment_tags_on_ordering"
  end

  create_table "attachment_tags_attachments", id: false, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "attachment_id", null: false
    t.bigint "attachment_tag_id", null: false
    t.index ["attachment_id"], name: "index_attachment_tags_attachments_on_attachment_id"
    t.index ["attachment_tag_id"], name: "index_attachment_tags_attachments_on_attachment_tag_id"
  end

  create_table "attachments", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "access_level", default: 1, null: false
    t.datetime "created_at", precision: nil, null: false
    t.integer "editable_block_id"
    t.string "file_content_type"
    t.string "file_file_name"
    t.integer "file_file_size"
    t.datetime "file_updated_at", precision: nil
    t.bigint "item_id"
    t.string "item_type"
    t.string "name"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["editable_block_id"], name: "index_attachments_on_editable_block_id"
    t.index ["item_type", "item_id"], name: "index_attachments_on_item_type_and_item_id"
    t.index ["name"], name: "index_attachments_on_name", unique: true
  end

  create_table "cached_duplicates", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "bucket_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user1_id", null: false
    t.integer "user2_id", null: false
    t.index ["bucket_type"], name: "index_cached_duplicates_on_bucket_type"
    t.index ["user1_id", "user2_id"], name: "index_cached_duplicates_on_user1_id_and_user2_id", unique: true
    t.index ["user2_id"], name: "fk_rails_eb3a6cb896"
  end

  create_table "carousel_items", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "carousel_name"
    t.datetime "created_at", null: false
    t.boolean "is_active"
    t.integer "ordering"
    t.text "tagline", size: :medium
    t.string "title"
    t.datetime "updated_at", null: false
    t.string "url"
    t.index ["is_active", "ordering"], name: "index_carousel_items_on_is_active_and_ordering"
  end

  create_table "children_techies", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "child_id"
    t.datetime "created_at", precision: nil, null: false
    t.integer "techie_id"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["child_id"], name: "index_children_techies_on_child_id"
    t.index ["techie_id"], name: "index_children_techies_on_techie_id"
  end

  create_table "climate_readings", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.decimal "dew_point_c", precision: 5, scale: 2
    t.decimal "raw_temperature", precision: 7, scale: 2
    t.string "raw_temperature_unit", limit: 1
    t.datetime "recorded_at", null: false
    t.decimal "relative_humidity", precision: 5, scale: 2
    t.bigint "sensor_id", null: false
    t.decimal "temperature_c", precision: 5, scale: 2
    t.datetime "updated_at", null: false
    t.index ["sensor_id", "recorded_at"], name: "index_climate_readings_on_sensor_id_and_recorded_at", unique: true
  end

  create_table "climate_sensors", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "active", default: false, null: false
    t.datetime "created_at", null: false
    t.string "display_name", null: false
    t.boolean "in_crypt", default: false, null: false
    t.string "last_error", limit: 500
    t.datetime "last_polled_at"
    t.decimal "latitude", precision: 9, scale: 6
    t.string "location"
    t.decimal "longitude", precision: 9, scale: 6
    t.string "placement", default: "indoor", null: false
    t.integer "position", default: 0, null: false
    t.string "source", default: "govee", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_climate_sensors_on_active"
  end

  create_table "companies", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "instagram"
    t.boolean "internal", default: false, null: false
    t.string "name", null: false
    t.boolean "reviewed", default: false, null: false
    t.string "slug"
    t.datetime "updated_at", null: false
    t.string "website"
    t.index ["name"], name: "index_companies_on_name", unique: true
    t.index ["slug"], name: "index_companies_on_slug", unique: true
  end

  create_table "complaints", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "comments", size: :medium
    t.datetime "created_at", null: false
    t.text "description", size: :medium
    t.boolean "resolved"
    t.string "subject"
    t.datetime "updated_at", null: false
  end

  create_table "delayed_jobs", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "attempts", default: 0
    t.datetime "created_at", precision: nil, null: false
    t.string "description"
    t.datetime "failed_at", precision: nil
    t.text "handler", size: :medium
    t.text "last_error", size: :medium
    t.datetime "locked_at", precision: nil
    t.string "locked_by"
    t.integer "priority", default: 0
    t.string "queue"
    t.datetime "run_at", precision: nil
    t.datetime "updated_at", precision: nil, null: false
    t.index ["priority", "run_at"], name: "delayed_jobs_priority"
  end

  create_table "departments", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "match_terms"
    t.string "name", null: false
    t.integer "ordering"
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_departments_on_name", unique: true
  end

  create_table "emails", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "attached_object_id", null: false
    t.string "attached_object_type", null: false
    t.datetime "created_at", null: false
    t.string "email"
    t.datetime "updated_at", null: false
    t.index ["attached_object_type", "attached_object_id"], name: "index_emails_on_attached_object"
    t.index ["email", "attached_object_id", "attached_object_type"], name: "index_emails_on_email_and_attached_object", unique: true
  end

  create_table "event_occurrences", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.json "access_flags"
    t.datetime "admission_at"
    t.boolean "cancelled"
    t.datetime "created_at", null: false
    t.datetime "ends_at"
    t.integer "event_id", null: false
    t.string "note"
    t.bigint "pretix_subevent_id"
    t.boolean "sold_out"
    t.datetime "starts_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "starts_at"], name: "index_event_occurrences_on_event_id_and_starts_at"
    t.index ["pretix_subevent_id"], name: "index_event_occurrences_on_pretix_subevent_id", unique: true
  end

  create_table "event_tags", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description", size: :medium
    t.string "name"
    t.bigint "ordering"
    t.integer "recommended_maintenance_debts"
    t.integer "recommended_staffing_debts"
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_event_tags_on_name", unique: true
    t.index ["ordering"], name: "index_event_tags_on_ordering"
  end

  create_table "event_tags_events", id: false, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.bigint "event_tag_id", null: false
    t.index ["event_id"], name: "index_event_tags_events_on_event_id"
    t.index ["event_tag_id"], name: "index_event_tags_events_on_event_tag_id"
  end

  create_table "events", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "age_guidance"
    t.string "author"
    t.decimal "booking_fee", precision: 8, scale: 2
    t.bigint "company_id"
    t.text "content_warnings", size: :medium
    t.datetime "created_at", precision: nil, null: false
    t.string "digital_programme_url"
    t.integer "doors_open_minutes_before"
    t.integer "duration_minutes"
    t.date "end_date"
    t.string "image_content_type"
    t.string "image_file_name"
    t.integer "image_file_size"
    t.datetime "image_updated_at", precision: nil
    t.boolean "is_public"
    t.integer "maintenance_debt_amount"
    t.date "maintenance_debt_start"
    t.text "members_only_text", size: :medium
    t.string "name"
    t.boolean "pretix_shown"
    t.string "pretix_slug_override"
    t.string "pretix_sync_error"
    t.boolean "pretix_sync_performances"
    t.datetime "pretix_synced_at"
    t.string "pretix_view"
    t.string "price"
    t.integer "proposal_id"
    t.text "publicity_text", size: :medium
    t.integer "season_id"
    t.string "slug"
    t.string "spark_seat_slug"
    t.integer "staffing_debt_amount"
    t.date "staffing_debt_start"
    t.date "start_date"
    t.string "tagline"
    t.json "ticket_prices"
    t.string "type"
    t.datetime "updated_at", precision: nil, null: false
    t.integer "venue_id"
    t.integer "xts_id"
    t.index ["author"], name: "index_events_on_author"
    t.index ["company_id"], name: "index_events_on_company_id"
    t.index ["end_date", "is_public"], name: "index_events_on_end_date_and_is_public"
    t.index ["proposal_id"], name: "index_events_on_proposal_id"
    t.index ["season_id"], name: "index_events_on_season_id"
    t.index ["slug"], name: "index_events_on_slug", unique: true
    t.index ["start_date", "end_date"], name: "index_events_on_date_range"
    t.index ["venue_id"], name: "index_events_on_venue_id"
  end

  create_table "fault_reports", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.text "description", size: :medium
    t.integer "fixed_by_id"
    t.string "item"
    t.integer "reported_by_id"
    t.integer "severity", default: 0
    t.integer "status", default: 0
    t.datetime "updated_at", precision: nil, null: false
    t.index ["fixed_by_id"], name: "index_fault_reports_on_fixed_by_id"
    t.index ["reported_by_id"], name: "index_fault_reports_on_reported_by_id"
    t.index ["severity"], name: "index_fault_reports_on_severity"
    t.index ["status"], name: "index_fault_reports_on_status"
  end

  create_table "group_licences", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "group_id"
    t.integer "user_id"
    t.integer "status", limit: 1, default: 0, null: false
    t.datetime "created_at", default: -> { "(now())" }, null: false
    t.datetime "started_at"
    t.datetime "expired_at"
    t.text "reason", size: :tiny
    t.index ["created_at"], name: "index_group_licences_on_created_at"
    t.index ["group_id", "status", "expired_at", "started_at", "user_id"], name: "index_group_licences_on_active_users_for_group"
    t.index ["group_id"], name: "index_group_licences_on_group_id"
    t.index ["status", "expired_at", "started_at"], name: "index_group_licences_on_active"
    t.index ["user_id", "group_id"], name: "index_group_licences_on_user_id_and_group_id"
    t.index ["user_id", "status", "expired_at", "started_at", "group_id"], name: "index_group_licences_on_active_groups_for_user"
  end

  create_table "groups", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "name"
    t.bigint "resource_id"
    t.string "resource_type"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["name", "resource_type", "resource_id"], name: "index_groups_on_name_and_resource_type_and_resource_id"
    t.index ["name"], name: "index_groups_on_name"
    t.index ["resource_type", "resource_id"], name: "index_groups_on_resource_type_and_resource_id"
  end

  create_table "groups_parents", id: false, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "parent_id", null: false
    t.integer "group_id", null: false
    t.index ["group_id"], name: "fk_rails_b8a5e5be6a"
    t.index ["parent_id"], name: "fk_rails_4fa933eab8"
  end

  create_table "maintenance_credits", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "maintenance_session_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["maintenance_session_id"], name: "index_maintenance_credits_on_maintenance_session_id"
    t.index ["user_id"], name: "index_maintenance_credits_on_user_id"
  end

  create_table "maintenance_sessions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "date"
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "marketing_creatives_categories", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name"
    t.string "name_on_profile"
    t.datetime "updated_at", null: false
    t.string "url"
    t.index ["name"], name: "index_marketing_creatives_categories_on_name", unique: true
    t.index ["name_on_profile"], name: "index_marketing_creatives_categories_on_name_on_profile", unique: true
    t.index ["url"], name: "index_marketing_creatives_categories_on_url", unique: true
  end

  create_table "marketing_creatives_category_infos", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "category_id"
    t.datetime "created_at", null: false
    t.text "description", size: :medium
    t.bigint "profile_id"
    t.datetime "updated_at", null: false
    t.index ["category_id", "profile_id"], name: "index_category_infos_on_category_and_profile", unique: true
    t.index ["profile_id"], name: "index_marketing_creatives_category_infos_on_profile_id"
  end

  create_table "marketing_creatives_profiles", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "about", size: :medium
    t.boolean "approved"
    t.text "contact", size: :medium
    t.datetime "created_at", null: false
    t.string "name"
    t.datetime "updated_at", null: false
    t.string "url"
    t.integer "user_id"
    t.index ["name"], name: "index_marketing_creatives_profiles_on_name", unique: true
    t.index ["url"], name: "index_marketing_creatives_profiles_on_url", unique: true
    t.index ["user_id"], name: "index_marketing_creatives_profiles_on_user_id", unique: true
  end

  create_table "mass_mails", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "body", size: :medium
    t.datetime "created_at", precision: nil, null: false
    t.boolean "draft"
    t.datetime "send_date", precision: nil
    t.integer "sender_id"
    t.string "subject"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["sender_id"], name: "index_mass_mails_on_sender_id"
  end

  create_table "mass_mails_users", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "mass_mail_id"
    t.integer "user_id"
    t.index ["mass_mail_id"], name: "index_mass_mails_users_on_mass_mail_id"
    t.index ["user_id"], name: "index_mass_mails_users_on_user_id"
  end

  create_table "membership_cards", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "card_number"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "user_id"
    t.index ["user_id"], name: "index_membership_cards_on_user_id", unique: true
  end

  create_table "news", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "author_id"
    t.text "body", size: :medium
    t.datetime "created_at", precision: nil, null: false
    t.string "image_content_type"
    t.string "image_file_name"
    t.integer "image_file_size"
    t.datetime "image_updated_at", precision: nil
    t.datetime "publish_date", precision: nil
    t.boolean "show_public"
    t.string "slug"
    t.string "title"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["author_id"], name: "index_news_on_author_id"
    t.index ["show_public", "publish_date"], name: "index_news_on_show_public_and_publish_date"
    t.index ["slug"], name: "index_news_on_slug", unique: true
  end

  create_table "newsletter_subscribers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "email"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["email"], name: "index_newsletter_subscribers_on_email", unique: true
  end

  create_table "oauth_access_grants", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "application_id", null: false
    t.string "code_challenge"
    t.string "code_challenge_method"
    t.datetime "created_at", precision: nil, null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", size: :medium, null: false
    t.bigint "resource_owner_id", null: false
    t.datetime "revoked_at", precision: nil
    t.string "scopes", default: "", null: false
    t.string "token", null: false
    t.index ["application_id"], name: "index_oauth_access_grants_on_application_id"
    t.index ["resource_owner_id"], name: "index_oauth_access_grants_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true
  end

  create_table "oauth_access_tokens", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "application_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.integer "expires_in"
    t.string "previous_refresh_token", default: "", null: false
    t.string "refresh_token"
    t.bigint "resource_owner_id"
    t.datetime "revoked_at", precision: nil
    t.string "scopes"
    t.string "token", null: false
    t.index ["application_id"], name: "index_oauth_access_tokens_on_application_id"
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true
  end

  create_table "oauth_applications", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "confidential", default: true, null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.text "redirect_uri", size: :medium, null: false
    t.string "scopes", default: "", null: false
    t.string "secret", null: false
    t.string "uid", null: false
    t.datetime "updated_at", null: false
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true
  end

  create_table "oauth_openid_requests", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "access_grant_id", null: false
    t.string "nonce", null: false
    t.index ["access_grant_id"], name: "index_oauth_openid_requests_on_access_grant_id"
  end

  create_table "opportunities", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "apply_url"
    t.boolean "approved"
    t.integer "approver_id"
    t.string "author"
    t.bigint "company_id"
    t.integer "compensation_type", default: 4, null: false
    t.string "contact_email"
    t.datetime "created_at", precision: nil, null: false
    t.integer "creator_id"
    t.string "dates"
    t.text "description", size: :medium
    t.integer "email_visibility", default: 0, null: false
    t.integer "experience_level", default: 0, null: false
    t.date "expiry_date"
    t.string "location"
    t.string "project"
    t.string "submitter_email"
    t.string "submitter_name"
    t.string "title"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["approved", "expiry_date"], name: "index_opportunities_on_approved_and_expiry"
    t.index ["approver_id"], name: "index_opportunities_on_approver_id"
    t.index ["company_id"], name: "index_opportunities_on_company_id"
    t.index ["creator_id"], name: "index_opportunities_on_creator_id"
  end

  create_table "opportunity_roles", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "department_id"
    t.string "note"
    t.integer "opportunity_id", null: false
    t.integer "ordering"
    t.string "position", null: false
    t.string "suggested_department"
    t.datetime "updated_at", null: false
    t.index ["department_id"], name: "index_opportunity_roles_on_department_id"
    t.index ["opportunity_id"], name: "index_opportunity_roles_on_opportunity_id"
  end

  create_table "picture_tags", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description", size: :medium
    t.string "name"
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_picture_tags_on_name", unique: true
  end

  create_table "picture_tags_pictures", id: false, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "picture_id", null: false
    t.bigint "picture_tag_id", null: false
    t.index ["picture_id"], name: "index_picture_tags_pictures_on_picture_id"
    t.index ["picture_tag_id"], name: "index_picture_tags_pictures_on_picture_tag_id"
  end

  create_table "pictures", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "access_level", default: 2, null: false
    t.datetime "created_at", precision: nil, null: false
    t.text "description", size: :medium
    t.integer "gallery_id"
    t.string "gallery_type"
    t.string "image_content_type"
    t.string "image_file_name"
    t.integer "image_file_size"
    t.datetime "image_updated_at", precision: nil
    t.datetime "updated_at", precision: nil, null: false
    t.index ["gallery_id"], name: "index_pictures_on_gallery_id"
    t.index ["gallery_type", "gallery_id"], name: "index_pictures_on_gallery_type_and_gallery_id"
    t.index ["gallery_type"], name: "index_pictures_on_gallery_type"
  end

  create_table "reimbursements_actual_allocations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.bigint "budget_id", null: false
    t.datetime "created_at", null: false
    t.bigint "eusa_actual_id", null: false
    t.datetime "updated_at", null: false
    t.index ["budget_id"], name: "index_reimbursements_actual_allocations_on_budget_id"
    t.index ["eusa_actual_id", "budget_id"], name: "index_reimb_actual_allocations_on_actual_and_budget", unique: true
    t.index ["eusa_actual_id"], name: "index_reimbursements_actual_allocations_on_eusa_actual_id"
  end

  create_table "reimbursements_area_owners", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "area_id", null: false
    t.datetime "created_at", null: false
    t.bigint "person_id", null: false
    t.datetime "updated_at", null: false
    t.index ["area_id", "person_id"], name: "index_reimbursements_area_owners_on_area_id_and_person_id", unique: true
    t.index ["area_id"], name: "index_reimbursements_area_owners_on_area_id"
    t.index ["person_id"], name: "index_reimbursements_area_owners_on_person_id"
  end

  create_table "reimbursements_areas", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "budget_basis", default: "expenses", null: false
    t.bigint "cost_centre_id"
    t.datetime "created_at", null: false
    t.bigint "financial_year_id"
    t.decimal "initial_budget", precision: 12, scale: 2
    t.string "name", null: false
    t.text "notes"
    t.datetime "updated_at", null: false
    t.index ["cost_centre_id"], name: "index_reimbursements_areas_on_cost_centre_id"
    t.index ["financial_year_id", "cost_centre_id", "name"], name: "index_reimbursements_areas_on_year_centre_name"
    t.index ["financial_year_id"], name: "index_reimbursements_areas_on_financial_year_id"
  end

  create_table "reimbursements_batch_attempts", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.date "bacs_date"
    t.string "batch_record_id"
    t.bigint "cost_centre_id", null: false
    t.datetime "created_at", null: false
    t.datetime "dismissed_at"
    t.string "dismissed_by_email"
    t.text "draft_web_link"
    t.text "error_messages"
    t.string "status", default: "building", null: false
    t.string "triggered_by_email"
    t.datetime "updated_at", null: false
    t.index ["cost_centre_id", "dismissed_at"], name: "idx_batch_attempts_on_cost_centre_and_dismissed"
    t.index ["cost_centre_id", "status"], name: "idx_on_cost_centre_id_status_4ce6fe61ad"
    t.index ["cost_centre_id"], name: "index_reimbursements_batch_attempts_on_cost_centre_id"
  end

  create_table "reimbursements_batches", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "airtable_record_id"
    t.datetime "created_at", null: false
    t.date "date_sent"
    t.string "draft_message_id"
    t.text "draft_web_link"
    t.string "name", default: "", null: false
    t.text "notes"
    t.boolean "producer_notifications_sent", default: false, null: false
    t.text "sharepoint_backup_url"
    t.datetime "updated_at", null: false
    t.index ["airtable_record_id"], name: "index_reimbursements_batches_on_airtable_record_id", unique: true
    t.index ["draft_message_id"], name: "index_reimbursements_batches_on_draft_message_id"
  end

  create_table "reimbursements_budget_forecasts", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "airtable_record_id"
    t.decimal "amount", precision: 12, scale: 2
    t.bigint "area_id"
    t.bigint "budget_id"
    t.bigint "budget_update_id"
    t.datetime "created_at", null: false
    t.date "date"
    t.text "reason"
    t.datetime "updated_at", null: false
    t.index ["airtable_record_id"], name: "index_reimbursements_budget_forecasts_on_airtable_record_id", unique: true
    t.index ["area_id"], name: "index_reimbursements_budget_forecasts_on_area_id"
    t.index ["budget_id"], name: "index_reimbursements_budget_forecasts_on_budget_id"
    t.index ["budget_update_id"], name: "index_reimbursements_budget_forecasts_on_budget_update_id"
    t.check_constraint "(`budget_id` is null) <> (`area_id` is null)", name: "budget_forecasts_exactly_one_owner"
  end

  create_table "reimbursements_budget_owners", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "budget_id", null: false
    t.datetime "created_at", null: false
    t.bigint "person_id", null: false
    t.datetime "updated_at", null: false
    t.index ["budget_id", "person_id"], name: "index_reimbursements_budget_owners_on_budget_id_and_person_id", unique: true
    t.index ["budget_id"], name: "index_reimbursements_budget_owners_on_budget_id"
    t.index ["person_id"], name: "index_reimbursements_budget_owners_on_person_id"
  end

  create_table "reimbursements_budget_updates", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "created_by_id"
    t.date "effective_date", null: false
    t.bigint "financial_year_id"
    t.text "note"
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_reimbursements_budget_updates_on_created_by_id"
    t.index ["financial_year_id"], name: "index_reimbursements_budget_updates_on_financial_year_id"
  end

  create_table "reimbursements_budgets", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "airtable_record_id"
    t.json "area_before_rollback"
    t.bigint "area_id"
    t.string "budget_type", default: "Expense", null: false
    t.bigint "cost_centre_id"
    t.datetime "created_at", null: false
    t.bigint "financial_year_id"
    t.decimal "initial_budget", precision: 12, scale: 2
    t.string "name", default: "", null: false
    t.string "name_before_area_rename"
    t.string "nominal_code", default: "", null: false
    t.text "notes"
    t.datetime "updated_at", null: false
    t.index ["airtable_record_id"], name: "index_reimbursements_budgets_on_airtable_record_id", unique: true
    t.index ["area_id"], name: "index_reimbursements_budgets_on_area_id"
    t.index ["cost_centre_id"], name: "index_reimbursements_budgets_on_cost_centre_id"
    t.index ["financial_year_id"], name: "index_reimbursements_budgets_on_financial_year_id"
    t.index ["nominal_code"], name: "index_reimbursements_budgets_on_nominal_code"
  end

  create_table "reimbursements_claim_shares", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.bigint "eusa_actual_id", null: false
    t.bigint "expense_id", null: false
    t.datetime "updated_at", null: false
    t.index ["eusa_actual_id"], name: "index_reimbursements_claim_shares_on_eusa_actual_id"
    t.index ["expense_id"], name: "index_reimbursements_claim_shares_on_expense_id", unique: true
  end

  create_table "reimbursements_cost_centres", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "authoriser_designation"
    t.string "authoriser_name"
    t.datetime "created_at", null: false
    t.string "eusa_code", null: false
    t.string "eusa_contact_name"
    t.string "eusa_recipient"
    t.string "eusa_signature_name"
    t.boolean "hidden_from_submitters", default: false, null: false
    t.string "key", null: false
    t.date "last_nightly_run_on"
    t.string "name", null: false
    t.string "nightly_run_days", default: "[2,4]", null: false
    t.string "notification_email"
    t.string "receive_mailbox", null: false
    t.string "send_mailbox", null: false
    t.string "sharepoint_bacs_drive_id"
    t.string "sharepoint_bacs_folder_id"
    t.string "sharepoint_receipts_drive_id"
    t.string "sharepoint_receipts_folder_id"
    t.string "sharepoint_site_url"
    t.string "short_code", limit: 16
    t.datetime "updated_at", null: false
    t.index ["eusa_code"], name: "index_reimbursements_cost_centres_on_eusa_code", unique: true
    t.index ["key"], name: "index_reimbursements_cost_centres_on_key", unique: true
    t.index ["receive_mailbox"], name: "index_reimbursements_cost_centres_on_receive_mailbox", unique: true
    t.index ["send_mailbox"], name: "index_reimbursements_cost_centres_on_send_mailbox", unique: true
  end

  create_table "reimbursements_eusa_actuals", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "airtable_record_id"
    t.bigint "budget_id"
    t.bigint "cost_centre_id"
    t.datetime "created_at", null: false
    t.decimal "credit", precision: 12, scale: 2
    t.date "date"
    t.decimal "debit", precision: 12, scale: 2
    t.bigint "expense_id"
    t.bigint "financial_year_id"
    t.datetime "imported_at"
    t.text "narrative"
    t.text "narrative_1"
    t.decimal "net", precision: 12, scale: 2
    t.string "nominal_code", default: "", null: false
    t.bigint "offset_of_id"
    t.string "period"
    t.string "reconciliation_status"
    t.string "ref"
    t.string "source_month", default: "", null: false
    t.datetime "updated_at", null: false
    t.index ["airtable_record_id"], name: "index_reimbursements_eusa_actuals_on_airtable_record_id", unique: true
    t.index ["budget_id"], name: "index_reimbursements_eusa_actuals_on_budget_id"
    t.index ["cost_centre_id"], name: "index_reimbursements_eusa_actuals_on_cost_centre_id"
    t.index ["expense_id"], name: "index_reimbursements_eusa_actuals_on_expense_id"
    t.index ["financial_year_id"], name: "index_reimbursements_eusa_actuals_on_financial_year_id"
    t.index ["nominal_code"], name: "index_reimbursements_eusa_actuals_on_nominal_code"
    t.index ["offset_of_id"], name: "index_reimbursements_eusa_actuals_on_offset_of_id", unique: true
    t.index ["period"], name: "index_reimbursements_eusa_actuals_on_period"
    t.index ["reconciliation_status"], name: "index_reimbursements_eusa_actuals_on_reconciliation_status"
    t.index ["source_month"], name: "index_reimbursements_eusa_actuals_on_source_month"
  end

  create_table "reimbursements_expenses", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "account_number_override"
    t.string "airtable_record_id"
    t.decimal "amount", precision: 12, scale: 2
    t.decimal "amount_excl_vat", precision: 12, scale: 2
    t.integer "auto_number"
    t.bigint "batch_id"
    t.string "bic_override"
    t.bigint "budget_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "expense_type", default: "Reimbursement", null: false
    t.bigint "financial_year_id"
    t.decimal "foreign_amount", precision: 12, scale: 2
    t.string "foreign_currency"
    t.string "iban_override"
    t.string "import_key"
    t.string "nominal_code_override"
    t.text "payee_name_override"
    t.date "payment_confirmed_date"
    t.string "payment_method", default: "uk_bacs", null: false
    t.string "payment_reference"
    t.bigint "person_id"
    t.boolean "producer_notified", default: false, null: false
    t.boolean "receipts_offloaded", default: false, null: false
    t.datetime "rejection_notified"
    t.text "rejection_reason"
    t.text "sharepoint_receipt_urls"
    t.string "sort_code_override"
    t.string "source_message_id"
    t.string "status", default: "Pending", null: false
    t.datetime "submitted_at"
    t.date "submitted_to_eusa_date"
    t.datetime "updated_at", null: false
    t.index ["airtable_record_id"], name: "index_reimbursements_expenses_on_airtable_record_id", unique: true
    t.index ["auto_number"], name: "index_reimbursements_expenses_on_auto_number", unique: true
    t.index ["batch_id"], name: "index_reimbursements_expenses_on_batch_id"
    t.index ["budget_id"], name: "index_reimbursements_expenses_on_budget_id"
    t.index ["financial_year_id"], name: "index_reimbursements_expenses_on_financial_year_id"
    t.index ["import_key"], name: "index_reimbursements_expenses_on_import_key", unique: true
    t.index ["person_id"], name: "index_reimbursements_expenses_on_person_id"
    t.index ["source_message_id"], name: "index_reimbursements_expenses_on_source_message_id", unique: true
    t.index ["status"], name: "index_reimbursements_expenses_on_status"
  end

  create_table "reimbursements_financial_years", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "active", default: false, null: false
    t.datetime "created_at", null: false
    t.date "ends_on"
    t.string "key", null: false
    t.string "label", null: false
    t.date "starts_on"
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_reimbursements_financial_years_on_active"
    t.index ["key"], name: "index_reimbursements_financial_years_on_key", unique: true
    t.index ["label"], name: "index_reimbursements_financial_years_on_label", unique: true
  end

  create_table "reimbursements_nominal_codes", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "code", null: false
    t.bigint "cost_centre_id", null: false
    t.datetime "created_at", null: false
    t.string "label", null: false
    t.datetime "updated_at", null: false
    t.index ["cost_centre_id", "code"], name: "index_reimbursements_nominal_codes_on_centre_and_code", unique: true
  end

  create_table "reimbursements_notification_logs", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "cost_centre_id"
    t.datetime "created_at", null: false
    t.string "kind", null: false
    t.string "recipient", null: false
    t.datetime "sent_at", null: false
    t.string "subject"
    t.datetime "updated_at", null: false
    t.index ["cost_centre_id", "sent_at"], name: "index_reimbursements_notification_logs_on_centre"
    t.index ["recipient", "sent_at"], name: "index_reimbursements_notification_logs_on_recipient"
    t.index ["sent_at", "id"], name: "index_reimbursements_notification_logs_on_sent_at"
  end

  create_table "reimbursements_owner_endorsements", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "budget_record_id", null: false
    t.datetime "created_at", null: false
    t.decimal "endorsed_amount", precision: 12, scale: 2
    t.datetime "endorsed_at", null: false
    t.string "endorsed_by_person_id"
    t.string "expense_record_id", null: false
    t.string "note"
    t.integer "overridden_by_id"
    t.datetime "updated_at", null: false
    t.index ["expense_record_id"], name: "index_reimbursements_owner_endorsements_on_expense_record_id", unique: true
    t.index ["overridden_by_id"], name: "index_reimbursements_owner_endorsements_on_overridden_by_id"
  end

  create_table "reimbursements_payment_details", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "account_number", default: "", null: false
    t.string "bic", default: "", null: false
    t.datetime "created_at", null: false
    t.string "iban", default: "", null: false
    t.text "notes"
    t.bigint "person_id", null: false
    t.string "sort_code", default: "", null: false
    t.datetime "updated_at", null: false
    t.boolean "verified", default: false, null: false
    t.index ["person_id"], name: "index_reimbursements_payment_details_on_person_id", unique: true
  end

  create_table "reimbursements_people", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "airtable_record_id"
    t.datetime "created_at", null: false
    t.string "email"
    t.string "name", default: "", null: false
    t.datetime "updated_at", null: false
    t.index ["airtable_record_id"], name: "index_reimbursements_people_on_airtable_record_id", unique: true
    t.index ["email"], name: "index_reimbursements_people_on_email", unique: true
  end

  create_table "reviews", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "body", size: :medium
    t.datetime "created_at", precision: nil, null: false
    t.integer "event_id"
    t.string "organisation"
    t.decimal "rating", precision: 2, scale: 1
    t.date "review_date"
    t.string "reviewer"
    t.string "title"
    t.datetime "updated_at", precision: nil, null: false
    t.string "url"
    t.index ["event_id"], name: "index_reviews_on_event_id"
  end

  create_table "solid_queue_blocked_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "concurrency_key", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "error", size: :medium
    t.bigint "job_id", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "active_job_id"
    t.text "arguments", size: :medium
    t.string "class_name", null: false
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "finished_at"
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.datetime "scheduled_at"
    t.datetime "updated_at", null: false
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "queue_name", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "hostname"
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.text "metadata", size: :medium
    t.string "name", null: false
    t.integer "pid", null: false
    t.bigint "supervisor_id"
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.datetime "run_at", null: false
    t.string "task_key", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "arguments", size: :medium
    t.string "class_name"
    t.string "command", limit: 2048
    t.datetime "created_at", null: false
    t.text "description", size: :medium
    t.string "key", null: false
    t.integer "priority", default: 0
    t.string "queue_name"
    t.string "schedule", null: false
    t.boolean "static", default: true, null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.datetime "scheduled_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.integer "value", default: 1, null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "team_members", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.integer "display_order"
    t.string "position"
    t.integer "teamwork_id"
    t.string "teamwork_type"
    t.datetime "updated_at", precision: nil, null: false
    t.integer "user_id"
    t.index ["display_order"], name: "index_team_members_on_display_order"
    t.index ["teamwork_id", "teamwork_type", "user_id"], name: "index_team_members_on_teamwork_and_user", unique: true
    t.index ["teamwork_id"], name: "index_team_members_on_teamwork_id"
    t.index ["teamwork_type", "teamwork_id"], name: "index_team_members_on_teamwork_type_and_id"
    t.index ["teamwork_type"], name: "index_team_members_on_teamwork_type"
    t.index ["user_id"], name: "index_team_members_on_user_id"
  end

  create_table "techies", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.integer "entry_year"
    t.string "name"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["name"], name: "index_techies_on_name", unique: true
  end

  create_table "users", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "airtable_person_id"
    t.string "associate_id"
    t.string "avatar_content_type"
    t.string "avatar_file_name"
    t.integer "avatar_file_size"
    t.datetime "avatar_updated_at", precision: nil
    t.text "bio", size: :medium
    t.string "calendar_email"
    t.string "calendar_token"
    t.date "consented"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "current_sign_in_at", precision: nil
    t.string "current_sign_in_ip"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "first_name"
    t.string "last_name"
    t.datetime "last_sign_in_at", precision: nil
    t.string "last_sign_in_ip"
    t.json "not_duplicate_user_ids"
    t.string "phone_number"
    t.string "pretix_customer_identifier", limit: 190
    t.datetime "profile_completed_at"
    t.string "profile_completion_salt"
    t.boolean "public_profile", default: true
    t.bigint "reimbursements_cost_centre_id"
    t.bigint "reimbursements_person_id"
    t.datetime "remember_created_at", precision: nil
    t.string "remember_token"
    t.datetime "reset_password_sent_at", precision: nil
    t.string "reset_password_token"
    t.integer "sign_in_count", default: 0
    t.string "student_id"
    t.datetime "updated_at", precision: nil, null: false
    t.string "username"
    t.string "unconfirmed_email"
    t.string "confirmation_token"
    t.datetime "confirmation_sent_at"
    t.datetime "confirmed_at"
    t.string "pretix_login_id"
    t.index ["associate_id"], name: "index_users_on_associate_id"
    t.index ["calendar_token"], name: "index_users_on_calendar_token", unique: true
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["last_name"], name: "index_users_on_last_name"
    t.index ["pretix_customer_identifier"], name: "index_users_on_pretix_customer_identifier", unique: true
    t.index ["pretix_login_id"], name: "index_users_on_pretix_login_id", unique: true
    t.index ["profile_completed_at"], name: "index_users_on_profile_completed_at"
    t.index ["reimbursements_cost_centre_id"], name: "index_users_on_reimbursements_cost_centre_id"
    t.index ["reimbursements_person_id"], name: "index_users_on_reimbursements_person_id", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["student_id"], name: "index_users_on_student_id"
  end

  create_table "venues", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "address", size: :medium
    t.datetime "created_at", precision: nil, null: false
    t.text "description", size: :medium
    t.string "image_content_type"
    t.string "image_file_name"
    t.integer "image_file_size"
    t.datetime "image_updated_at", precision: nil
    t.string "location"
    t.string "name"
    t.string "tagline"
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "versions", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil
    t.string "event", null: false
    t.integer "item_id", null: false
    t.string "item_type", limit: 191, null: false
    t.text "object", size: :long
    t.string "version_note"
    t.string "whodunnit"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  create_table "video_links", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "access_level", default: 1, null: false
    t.datetime "created_at", null: false
    t.bigint "item_id"
    t.string "item_type"
    t.string "link", null: false
    t.string "name", null: false
    t.integer "order"
    t.datetime "updated_at", null: false
    t.index ["item_type", "item_id"], name: "index_video_links_on_item_type_and_item_id"
  end

  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "admin_answers", "admin_questions", column: "question_id"
  add_foreign_key "admin_debt_notifications", "users"
  add_foreign_key "admin_feedbacks", "events", column: "show_id"
  add_foreign_key "admin_maintenance_debts", "events", column: "show_id"
  add_foreign_key "admin_maintenance_debts", "maintenance_credits"
  add_foreign_key "admin_maintenance_debts", "users"
  add_foreign_key "admin_proposals_proposals", "admin_proposals_calls", column: "call_id"
  add_foreign_key "admin_questionnaires_questionnaires", "events"
  add_foreign_key "admin_staffing_debts", "admin_staffing_jobs", on_delete: :nullify
  add_foreign_key "admin_staffing_debts", "events", column: "show_id"
  add_foreign_key "admin_staffing_debts", "users"
  add_foreign_key "admin_staffing_jobs", "users"
  add_foreign_key "cached_duplicates", "users", column: "user1_id"
  add_foreign_key "cached_duplicates", "users", column: "user2_id"
  add_foreign_key "climate_readings", "climate_sensors", column: "sensor_id", on_delete: :cascade
  add_foreign_key "event_occurrences", "events"
  add_foreign_key "events", "admin_proposals_proposals", column: "proposal_id"
  add_foreign_key "events", "companies"
  add_foreign_key "events", "events", column: "season_id", on_delete: :nullify
  add_foreign_key "events", "venues"
  add_foreign_key "fault_reports", "users", column: "fixed_by_id", on_delete: :nullify
  add_foreign_key "fault_reports", "users", column: "reported_by_id", on_delete: :nullify
  add_foreign_key "group_licences", "groups"
  add_foreign_key "group_licences", "users"
  add_foreign_key "groups_parents", "groups"
  add_foreign_key "groups_parents", "groups", column: "parent_id"
  add_foreign_key "maintenance_credits", "maintenance_sessions"
  add_foreign_key "maintenance_credits", "users"
  add_foreign_key "marketing_creatives_category_infos", "marketing_creatives_categories", column: "category_id"
  add_foreign_key "marketing_creatives_category_infos", "marketing_creatives_profiles", column: "profile_id"
  add_foreign_key "marketing_creatives_profiles", "users"
  add_foreign_key "mass_mails", "users", column: "sender_id", on_delete: :nullify
  add_foreign_key "membership_cards", "users"
  add_foreign_key "news", "users", column: "author_id"
  add_foreign_key "oauth_access_grants", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_access_tokens", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_openid_requests", "oauth_access_grants", column: "access_grant_id", on_delete: :cascade
  add_foreign_key "opportunities", "companies"
  add_foreign_key "opportunities", "users", column: "approver_id", on_delete: :nullify
  add_foreign_key "opportunities", "users", column: "creator_id", on_delete: :nullify
  add_foreign_key "opportunity_roles", "departments"
  add_foreign_key "opportunity_roles", "opportunities"
  add_foreign_key "reimbursements_actual_allocations", "reimbursements_budgets", column: "budget_id"
  add_foreign_key "reimbursements_actual_allocations", "reimbursements_eusa_actuals", column: "eusa_actual_id"
  add_foreign_key "reimbursements_area_owners", "reimbursements_areas", column: "area_id"
  add_foreign_key "reimbursements_area_owners", "reimbursements_people", column: "person_id"
  add_foreign_key "reimbursements_areas", "reimbursements_cost_centres", column: "cost_centre_id"
  add_foreign_key "reimbursements_areas", "reimbursements_financial_years", column: "financial_year_id"
  add_foreign_key "reimbursements_batch_attempts", "reimbursements_cost_centres", column: "cost_centre_id"
  add_foreign_key "reimbursements_budget_forecasts", "reimbursements_areas", column: "area_id"
  add_foreign_key "reimbursements_budget_forecasts", "reimbursements_budget_updates", column: "budget_update_id"
  add_foreign_key "reimbursements_budget_forecasts", "reimbursements_budgets", column: "budget_id"
  add_foreign_key "reimbursements_budget_owners", "reimbursements_budgets", column: "budget_id"
  add_foreign_key "reimbursements_budget_owners", "reimbursements_people", column: "person_id"
  add_foreign_key "reimbursements_budget_updates", "reimbursements_financial_years", column: "financial_year_id"
  add_foreign_key "reimbursements_budget_updates", "users", column: "created_by_id"
  add_foreign_key "reimbursements_budgets", "reimbursements_areas", column: "area_id"
  add_foreign_key "reimbursements_budgets", "reimbursements_cost_centres", column: "cost_centre_id"
  add_foreign_key "reimbursements_budgets", "reimbursements_financial_years", column: "financial_year_id"
  add_foreign_key "reimbursements_claim_shares", "reimbursements_eusa_actuals", column: "eusa_actual_id"
  add_foreign_key "reimbursements_claim_shares", "reimbursements_expenses", column: "expense_id"
  add_foreign_key "reimbursements_eusa_actuals", "reimbursements_budgets", column: "budget_id"
  add_foreign_key "reimbursements_eusa_actuals", "reimbursements_cost_centres", column: "cost_centre_id"
  add_foreign_key "reimbursements_eusa_actuals", "reimbursements_eusa_actuals", column: "offset_of_id"
  add_foreign_key "reimbursements_eusa_actuals", "reimbursements_expenses", column: "expense_id"
  add_foreign_key "reimbursements_eusa_actuals", "reimbursements_financial_years", column: "financial_year_id"
  add_foreign_key "reimbursements_expenses", "reimbursements_batches", column: "batch_id"
  add_foreign_key "reimbursements_expenses", "reimbursements_budgets", column: "budget_id"
  add_foreign_key "reimbursements_expenses", "reimbursements_financial_years", column: "financial_year_id"
  add_foreign_key "reimbursements_expenses", "reimbursements_people", column: "person_id"
  add_foreign_key "reimbursements_nominal_codes", "reimbursements_cost_centres", column: "cost_centre_id"
  add_foreign_key "reimbursements_notification_logs", "reimbursements_cost_centres", column: "cost_centre_id"
  add_foreign_key "reimbursements_owner_endorsements", "users", column: "overridden_by_id"
  add_foreign_key "reimbursements_payment_details", "reimbursements_people", column: "person_id"
  add_foreign_key "reviews", "events"
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "team_members", "users"
  add_foreign_key "users", "reimbursements_cost_centres", on_delete: :nullify
  add_foreign_key "users", "reimbursements_people"
end
