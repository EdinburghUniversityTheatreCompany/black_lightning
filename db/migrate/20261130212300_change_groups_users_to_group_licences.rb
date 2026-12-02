class ChangeGroupsUsersToGroupLicences < ActiveRecord::Migration[8.1]
  def change
    safety_assured do
      rename_table :groups_users, :group_licences
      change_table :group_licences do |t|
        t.column :id, :primary_key

        t.integer :status, limit: 1, null: false, default: 0
        t.datetime :created_at, null: false, default: -> { "(CURRENT_TIMESTAMP())" }
        t.datetime :started_at, null: true
        t.datetime :expired_at, null: true
        t.tinytext :reason
        t.index :created_at

        # we most commonly either want to query
        # (1) whether a given user is in a given group.
        # (2) all the active users in a given group.
        # (3) all the active groups for a given user.
        # (4) all the active licences.
        # so the below indices are for those queries in particular.

        # the number of active licences for either a given group or user
        # may be large, but the number of licences for a group/user pair
        # (which there is a pre-existing index for) is assumed to be very small,
        # so we don't index the other columns like below.
        t.index [ :user_id, :status, :expired_at, :started_at, :group_id ],
          name: "index_group_licences_on_active_groups_for_user"
        t.index [ :group_id, :status, :expired_at, :started_at, :user_id ],
          name: "index_group_licences_on_active_users_for_group"
        t.index [ :status, :expired_at, :started_at ],
          name: "index_group_licences_on_active"
      end
    end
  end
end
