# == Schema Information
#
# Table name: group_licences
# Database name: primary
#
#  id         :bigint           not null, primary key
#  expired_at :datetime
#  reason     :text(255)
#  started_at :datetime
#  status     :integer          default(0), not null
#  created_at :datetime         not null
#  group_id   :integer
#  user_id    :integer
#
# Indexes
#
#  index_group_licences_on_active                  (status,expired_at,started_at)
#  index_group_licences_on_active_groups_for_user  (user_id,status,expired_at,started_at,group_id)
#  index_group_licences_on_active_users_for_group  (group_id,status,expired_at,started_at,user_id)
#  index_group_licences_on_created_at              (created_at)
#  index_group_licences_on_group_id                (group_id)
#  index_group_licences_on_user_id_and_group_id    (user_id,group_id)
#
class GroupLicence < ApplicationRecord
    validates_comparison_of :started_at, less_than: :expired_at, allow_nil: true

    belongs_to :group
    belongs_to :user

    enum :status, [ :active, :revoked ], default: :active

    scope :active, -> { where(status: :active) }

    def revoke
        update!(status: :revoked)
    end

    def restore
        update!(status: :active)
    end
end
