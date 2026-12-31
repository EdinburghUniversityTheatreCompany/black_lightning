class AddEmailConfirmationToUsers < ActiveRecord::Migration[8.1]
  # Nullable and unknown to the outgoing container, so its writes still work.
  # No confirmed_at backfill: User#confirmation_required? is false.
  def change
    add_column :users, :unconfirmed_email, :string, if_not_exists: true
    add_column :users, :confirmation_token, :string, if_not_exists: true
    add_column :users, :confirmation_sent_at, :datetime, if_not_exists: true
    add_column :users, :confirmed_at, :datetime, if_not_exists: true
    add_index :users, :confirmation_token, unique: true, if_not_exists: true
  end
end
