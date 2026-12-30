# == Schema Information
#
# Table name: groups
# Database name: primary
#
#  id            :integer          not null, primary key
#  name          :string(255)
#  resource_type :string(255)
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  resource_id   :bigint
#
# Indexes
#
#  index_groups_on_name                                    (name)
#  index_groups_on_name_and_resource_type_and_resource_id  (name,resource_type,resource_id)
#  index_groups_on_resource_type_and_resource_id           (resource_type,resource_id)
#
class Group < ApplicationRecord
  # Length validations enforcing database column limits
  validates :name, :resource_type, length: { maximum: 255 }
  validates :resource_type, length: { maximum: 255 }
  # Groups the code names directly (`in_group`), so they cannot be renamed.
  # Matched case-insensitively: the code asks for :member and "Member" alike. Archiving is
  # unaffected, as it creates a suffixed sibling.
  HARDCODED_NAMES = [ "Admin", "Committee", "Member", "Life Member", "DM Trained", "Business Manager", "First Aid Trained", "Bar Trained", "Tool Trained", "Opportunity Reviewer", "Advance Proposal Checker" ].freeze
  NON_PURGEABLE_NAMES = [ "member", "life member" ]

  validates :name, presence: true
  validate :name_not_hardcoded

  before_destroy :prevent_hardcoded_destruction

  has_and_belongs_to_many :parents, class_name: "Group", join_table: :groups_parents, foreign_key: :group_id, association_foreign_key: :parent_id
  has_and_belongs_to_many :children, class_name: "Group", join_table: :groups_parents, foreign_key: :parent_id, association_foreign_key: :group_id

  has_and_belongs_to_many :permissions, class_name: "Admin::Permission"

  has_many :licences, class_name: "GroupLicence", dependent: :destroy
  has_many :users, -> { merge(GroupLicence.active) }, through: :licences

  belongs_to :resource, polymorphic: true, optional: true

  accepts_nested_attributes_for :children, :parents, reject_if: :all_blank, allow_destroy: true

  scope :trained, -> { where("name LIKE ?", "%Trained%") }

  normalizes :name, with: ->(name) { name&.strip }

  def self.ransackable_attributes(auth_object = nil)
    %w[name]
  end

  def self.ransackable_associations(auth_object = nil)
    []
  end

  def self.hardcoded_name?(name)
    HARDCODED_NAMES.any? { |hardcoded| hardcoded.casecmp?(name.to_s.strip) }
  end

  # Asks MySQL, as .resolve does: its collation also matches "Ádmin" to "Admin".
  def self.resolves_as_hardcoded?(name)
    HARDCODED_NAMES.any? do |hardcoded|
      sql = sanitize_sql([ "SELECT :name COLLATE utf8mb4_unicode_ci LIKE :hardcoded", { name: name.to_s, hardcoded: hardcoded } ])
      connection.select_value(sql) == 1
    end
  end

  def self.resolve(group)
    if group.is_a? String
      group = Group.where("LOWER(name) LIKE ?", "#{group.downcase}").first
    elsif group.is_a? Symbol
      group = Group.where("LOWER(name) LIKE ?", "#{group.downcase}").first
    elsif not (group.is_a? Group)
      # who am i to complain?
    end

    group
  end

  # Removes all users from the group.
  def purge(method)
    # You cannot purge certain group.
    return false if NON_PURGEABLE_NAMES.include?(name.downcase.strip)

    if method == :revoke
      licences.active.update_all(status: :revoked)
    elsif method == :expire
      now = DateTime.current
      licences.active.where(expired_at: [ nil, now.. ]).update_all(expired_at: now)
    else
      raise ArgumentError, "expected :revoke or :expire"
    end
  end

  # Moves all users on this group to a new group with the academic year shorthand as a suffix.
  # This new group has no permissions, and the existing group keeps all permissions.
  def archive(suffix)
    if suffix.blank?
      errors.add(:base, "Suffix cannot be blank when archiving a group")
      return false
    end

    # Captured BEFORE the clear (`users.clear` is delete_all and fires no callbacks), and
    # synced only after the commit so a rollback is never announced to pretix.
    archived_user_ids = users.ids

    ActiveRecord::Base.transaction do
      # Create or find the archival group and move all users over.
      group = Group.find_or_create_by(name: "#{name} #{suffix}")
      self.licences.update_all(group_id: group.id)
    end

    sync_pretix_memberships(archived_user_ids)
    true
  end

  def children_attributes=(attributes)
    cycle_through_attributes(attributes, children)
  end

  def parents_attributes=(attributes)
    cycle_through_attributes(attributes, parents)
  end

  def name_not_hardcoded
    return if new_record? || name.to_s.casecmp?(name_was.to_s)

    if Group.hardcoded_name?(name_was)
      errors.add(:name, "is hardcoded and cannot be altered")
    elsif Group.resolves_as_hardcoded?(name)
      errors.add(:name, "is reserved for a group the site itself uses")
    end
  end

  def trained_group?
    name&.include?("Trained")
  end

  def remove_user(user)
    user.leave_group self
  end

  private

  # Only entitling groups are worth a pretix round trip.
  def sync_pretix_memberships(user_ids)
    return unless Pretix::MembershipSync::ENTITLING_ROLES.include?(name.to_s.downcase.strip)

    Pretix::SyncMembershipJob.enqueue_for(user_ids)
  end

  def prevent_hardcoded_destruction
    return unless Group.hardcoded_name?(name)

    errors.add(:base, "Cannot delete hardcoded group '#{name}' as it is referenced in code")
    throw(:abort)
  end

  def cycle_through_attributes(attributes, collection)
    attributes.each do |attribute|
      id = attribute[1][:id]
      next if id == ""

      group = Group.find(id)

      collection << group unless collection.all.include?(group)

      collection.delete(group) if attribute[1][:_destroy] == "1"
    end
  end
end
