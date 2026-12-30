class MakePayeeAccountUnique < ActiveRecord::Migration[8.1]
  # No payee in production had two accounts on 2026-12-30.
  def up = swap_index(unique: true)

  def down = swap_index(unique: false)

  private

  # One ALTER, because MySQL refuses to drop the only index behind a foreign key.
  def swap_index(unique:)
    name = "index_users_on_reimbursements_person_id"
    safety_assured do
      execute "ALTER TABLE `users` DROP INDEX `#{name}`, ADD #{'UNIQUE ' if unique}INDEX `#{name}` (`reimbursements_person_id`)"
    end
  end
end
