class AddUniqueIndexesBehindUniquenessValidations < ActiveRecord::Migration[8.1]
  # Production had no duplicates in any of these on 2026-12-30.
  NEW = [
    [ :admin_proposals_call_question_templates, :name ],
    [ :admin_questionnaires_questionnaire_templates, :name ],
    [ :admin_staffing_templates, :name ],
    [ :admin_editable_blocks, :name ],
    [ :attachment_tags, :name ],
    [ :event_tags, :name ],
    [ :picture_tags, :name ],
    [ :techies, :name ],
    [ :companies, :name ],
    [ :events, :slug ],
    [ :marketing_creatives_categories, :name ],
    [ :marketing_creatives_categories, :name_on_profile ],
    [ :marketing_creatives_profiles, :name ],
    [ :reimbursements_cost_centres, :eusa_code ],
    [ :reimbursements_cost_centres, :receive_mailbox ],
    [ :reimbursements_cost_centres, :send_mailbox ]
  ].freeze

  # These already had a plain index.
  UPGRADED = [
    [ :news, :slug ],
    [ :marketing_creatives_categories, :url ],
    [ :marketing_creatives_profiles, :url ],
    [ :marketing_creatives_profiles, :user_id ],
    [ :membership_cards, :user_id ],
    [ :reimbursements_eusa_actuals, :offset_of_id ]
  ].freeze

  def up
    # MySQL commits each statement, so if_not_exists lets a failed run start again.
    NEW.each { |table, column| add_index table, column, unique: true, if_not_exists: true }
    UPGRADED.each { |table, column| swap_index(table, column, unique: true) }

    # Replaces the index on category_id alone, which it covers.
    add_index :marketing_creatives_category_infos, [ :category_id, :profile_id ],
              unique: true, name: "index_category_infos_on_category_and_profile", if_not_exists: true
    remove_index :marketing_creatives_category_infos, :category_id, if_exists: true
  end

  def down
    add_index :marketing_creatives_category_infos, :category_id, if_not_exists: true
    remove_index :marketing_creatives_category_infos, name: "index_category_infos_on_category_and_profile", if_exists: true

    UPGRADED.reverse_each { |table, column| swap_index(table, column, unique: false) }
    NEW.reverse_each { |table, column| remove_index table, column, if_exists: true }
  end

  private

  # One ALTER, because MySQL refuses to drop the only index behind a foreign key.
  def swap_index(table, column, unique:)
    name = "index_#{table}_on_#{column}"
    safety_assured do
      execute "ALTER TABLE `#{table}` DROP INDEX `#{name}`, ADD #{'UNIQUE ' if unique}INDEX `#{name}` (`#{column}`)"
    end
  end
end
