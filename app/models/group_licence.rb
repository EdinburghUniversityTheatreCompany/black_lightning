# == Schema Information
#
# Table name: group_licences
# Database name: primary
#
#  id         :bigint           not null, primary key
#  expired_at :datetime
#  reason     :text(255)
#  started_at :datetime
#  status     :integer          default("active"), not null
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
# Foreign Keys
#
#  fk_rails_...  (group_id => groups.id)
#  fk_rails_...  (user_id => users.id)
#
class GroupLicence < ApplicationRecord
    validates :reason, length: { maximum: 255 }, allow_nil: true
    validate :validate_expiry_date
    validate :validate_unique

    belongs_to :group
    belongs_to :user

    before_create :ensure_started_at_set

    enum :status, [ :active, :revoked ], default: :active, instance_methods: false

    scope :active, -> {
        now = DateTime.current
        q = "status = 0 AND (expired_at IS NULL OR expired_at > ?) AND (started_at IS NULL OR started_at <= ?)"
        where([ q, now, now ])
    }

    scope :inactive, -> {
        now = DateTime.current
        q = "status = 1 OR (expired_at IS NOT NULL AND expired_at <= ?) OR (started_at IS NOT NULL AND started_at > ?)"
        where([ q, now, now ])
    }

    def status
        return :revoked if super == "revoked"

        now = DateTime.current
        return :expired unless expired_at.blank? || expired_at > now
        return :future unless started_at.blank? || started_at <= now

        :active
    end

    def active? = status == :active
    def future? = status == :future
    def expired? = status == :expired
    def revoked? = status == :revoked

    def unique?
        # if not active or upcoming, then unique.
        return true if expired? || revoked?

        # check the association presence because used during license creation
        return true if user.nil? || group.nil?

        q = GroupLicence.active.where(user: user, group: group)
        # likewise, gate id check if no id yet
        logger.info q.to_a
        q = q.where.not(id: id) if !new_record?
        q.empty?
    end

    def self.ransackable_attributes(auth_object = nil)
        return [] unless auth_object.can? :view_details, GroupLicence
        %w[status show_inactive reason]
    end

    def self.ransackable_associations(auth_object = nil)
        %w[group user]
    end

    def revoke
        update(status: :revoked)
    end

    def restore
        update(status: :active)
    end

    def force_expire
        update(started_at: nil, expired_at: 100.years.ago)
    end

    private

    def validate_expiry_date
        if started_at.present? && expired_at.present? && started_at > expired_at
            errors.add(:expired_at, "expiry cannot be before start date")
        end
    end

    def validate_unique
        unless unique?
            errors.add(:user_id, "group licences must be unique")
        end
    end

    def ensure_started_at_set
        self.started_at ||= DateTime.current
    end
end
