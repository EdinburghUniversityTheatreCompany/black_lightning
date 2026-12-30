class AddMissingForeignKeys < ActiveRecord::Migration[8.1]
  # Production had no orphans in any of these on 2026-12-30.
  RESTRICTED = [
    [ :group_licences, :group_id, :groups ],
    [ :group_licences, :user_id, :users ],
    [ :team_members, :user_id, :users ],
    [ :membership_cards, :user_id, :users ],
    [ :news, :author_id, :users ],
    [ :admin_staffing_jobs, :user_id, :users ],
    [ :admin_staffing_debts, :user_id, :users ],
    [ :admin_staffing_debts, :show_id, :events ],
    [ :admin_maintenance_debts, :user_id, :users ],
    [ :admin_maintenance_debts, :show_id, :events ],
    [ :maintenance_credits, :maintenance_session_id, :maintenance_sessions ],
    [ :events, :venue_id, :venues ],
    [ :reviews, :event_id, :events ],
    [ :admin_feedbacks, :show_id, :events ],
    [ :admin_questionnaires_questionnaires, :event_id, :events ],
    [ :admin_proposals_proposals, :call_id, :admin_proposals_calls ],
    [ :admin_answers, :question_id, :admin_questions ]
  ].freeze

  NULLIFIED = [
    [ :opportunities, :creator_id, :users ],
    [ :opportunities, :approver_id, :users ],
    [ :mass_mails, :sender_id, :users ],
    [ :fault_reports, :reported_by_id, :users ],
    [ :fault_reports, :fixed_by_id, :users ]
  ].freeze

  def up
    RESTRICTED.each { |table, column, parent| add_key(table, column, parent) }
    NULLIFIED.each { |table, column, parent| add_key(table, column, parent, on_delete: :nullify) }
  end

  def down
    (RESTRICTED + NULLIFIED).reverse_each { |table, column, _| remove_foreign_key table, column: column, if_exists: true }
  end

  private

  # foreign_key_checks = 0 avoids locking the table for a copy, but also skips checking the rows
  # already there, so this checks them first.
  def add_key(table, column, parent, **options)
    return if foreign_key_exists?(table, column: column)

    orphans = select_value(<<~SQL.squish).to_i
      SELECT COUNT(*) FROM `#{table}` child LEFT JOIN `#{parent}` parent ON parent.id = child.`#{column}`
      WHERE child.`#{column}` IS NOT NULL AND parent.id IS NULL
    SQL
    raise "#{orphans} #{table} rows have a #{column} missing from #{parent}: fix them first" if orphans.positive?

    safety_assured do
      execute "SET SESSION foreign_key_checks = 0"
      add_foreign_key table, parent, column: column, **options
    ensure
      execute "SET SESSION foreign_key_checks = 1"
    end
  end
end
