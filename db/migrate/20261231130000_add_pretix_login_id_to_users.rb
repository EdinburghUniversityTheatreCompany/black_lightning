class AddPretixLoginIdToUsers < ActiveRecord::Migration[8.1]
  # Nullable: the outgoing container does not know it. NULL means "signs in to the shop as their email".
  def change
    add_column :users, :pretix_login_id, :string, if_not_exists: true
    add_index :users, :pretix_login_id, unique: true, if_not_exists: true
  end
end
