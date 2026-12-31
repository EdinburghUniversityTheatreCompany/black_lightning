##
# Model used by Devise for users.
#
# == Schema Information
#
# Table name: users
# Database name: primary
#
#  id                            :integer          not null, primary key
#  bio                           :text(16777215)
#  calendar_email                :string(255)
#  calendar_token                :string(255)
#  confirmation_sent_at          :datetime
#  confirmation_token            :string(255)
#  confirmed_at                  :datetime
#  consented                     :date
#  current_sign_in_at            :datetime
#  current_sign_in_ip            :string(255)
#  email                         :string(255)      default(""), not null
#  encrypted_password            :string(255)      default(""), not null
#  first_name                    :string(255)
#  last_name                     :string(255)
#  last_sign_in_at               :datetime
#  last_sign_in_ip               :string(255)
#  not_duplicate_user_ids        :json
#  phone_number                  :string(255)
#  pretix_customer_identifier    :string(190)
#  profile_completed_at          :datetime
#  profile_completion_salt       :string(255)
#  public_profile                :boolean          default(TRUE)
#  remember_created_at           :datetime
#  remember_token                :string(255)
#  reset_password_sent_at        :datetime
#  reset_password_token          :string(255)
#  sign_in_count                 :integer          default(0)
#  unconfirmed_email             :string(255)
#  username                      :string(255)
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#  airtable_person_id            :string(255)
#  associate_id                  :string(255)
#  pretix_login_id               :string(255)
#  reimbursements_cost_centre_id :bigint
#  reimbursements_person_id      :bigint
#  student_id                    :string(255)
#
# Indexes
#
#  index_users_on_associate_id                   (associate_id)
#  index_users_on_calendar_token                 (calendar_token) UNIQUE
#  index_users_on_confirmation_token             (confirmation_token) UNIQUE
#  index_users_on_email                          (email) UNIQUE
#  index_users_on_last_name                      (last_name)
#  index_users_on_pretix_customer_identifier     (pretix_customer_identifier) UNIQUE
#  index_users_on_pretix_login_id                (pretix_login_id) UNIQUE
#  index_users_on_profile_completed_at           (profile_completed_at)
#  index_users_on_reimbursements_cost_centre_id  (reimbursements_cost_centre_id)
#  index_users_on_reimbursements_person_id       (reimbursements_person_id) UNIQUE
#  index_users_on_reset_password_token           (reset_password_token) UNIQUE
#  index_users_on_student_id                     (student_id)
#
# Foreign Keys
#
#  fk_rails_...  (reimbursements_cost_centre_id => reimbursements_cost_centres.id) ON DELETE => nullify
#  fk_rails_...  (reimbursements_person_id => reimbursements_people.id)
#
class User < ApplicationRecord
  include ErrorReporting

  # Paperclip's metadata, unused since the files moved to ActiveStorage. A later deploy drops them.
  self.ignored_columns += %w[avatar_content_type avatar_file_name avatar_file_size avatar_updated_at]

  validates :email, :encrypted_password, :reset_password_token, :current_sign_in_ip, :last_sign_in_ip,
            :first_name, :last_name, :phone_number, :username,
            :remember_token, :student_id, :associate_id, :calendar_token, :calendar_email,
            :profile_completion_salt, :unconfirmed_email, :confirmation_token, :pretix_login_id, length: { maximum: 255 }
  validates :bio, length: { maximum: 16777215 }
  before_save :unify_numbers
  before_save :ensure_profile_completion_salt

  has_paper_trail skip: %i[confirmation_token]

  ###############
  # Permissions
  ###############
  # Users have an additional permission called view_shows_and_bio.
  # If an user has this permission, they can see the bio, avatar, and shows of the user they have the permission for.
  # It allows you to keep read for people who can see ALL info, including email and phone number.
  # Guests have :view_shows_and_bio for all users who have set public_profile to true
  ##############

  # Include default devise modules. Others available are:
  # :token_authenticatable, :confirmable,
  # :lockable, :timeoutable and :omniauthable
  # devise :ldap_authenticatable, :recoverable, :rememberable, :trackable, :registerable

  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable, :confirmable

  # Below devise, whose before_update puts the old address back until the new one is confirmed.
  before_validation :extract_student_id_from_email, on: :create # replaces a mistyped id
  before_update :extract_student_id_from_email, if: :email_changed?
  before_create :keep_pretix_login
  before_update :keep_pretix_login, if: :email_changed?
  before_update :cancel_pending_email
  before_update :forget_remembered_browsers, if: :encrypted_password_changed?
  has_secure_token :calendar_token

  # complete_profile! rotates the salt, so a used link stops working.
  generates_token_for :profile_completion, expires_in: 7.days do
    profile_completion_salt
  end
  # Never confirmation_token: the value is readable in the link, which whoever asked may receive.
  generates_token_for(:stop_email_change, expires_in: 3.days) { email }

  # set our own validations
  validates :phone_number, allow_blank: true, format: { with: /\A(\(?\+?[0-9]*\)?)?[0-9_\- \(\)]*\z/, message: "Please enter a valid mobile number" }
  validates :email, presence: true
  validates :calendar_email, allow_blank: true, format: { with: URI::MailTo::EMAIL_REGEXP, message: "must be a valid email address" }

  validates :avatar, content_type: %i[png jpg jpeg gif webp]
  validates :student_id,
    format: {
      with: /\As\d{7}\z/,
      message: "must be in format s1234567 (s followed by 7 digits)",
      allow_blank: true
    }
  validates :associate_id,
    format: {
      with: /\AASSOC\d+\z/i,
      message: "must be in format ASSOC123456 (ASSOC followed by digits)",
      allow_blank: true
    }

  # The linked reimbursements payee. airtable_person_id is import provenance, never written.
  belongs_to :reimbursements_person, class_name: "Reimbursements::Person",
             optional: true, inverse_of: :user

  # A finance user's home cost centre: decorates their finance links and the import wizards'
  # preselect only. Bare finance URLs still mean every centre.
  belongs_to :reimbursements_cost_centre, class_name: "Reimbursements::CostCentre", optional: true

  # An erasure request is served by deleting the account, so this must reach the linked payee's
  # bank details (the association above only nullifies). The payee and its claims stay as
  # financial records.
  before_destroy :erase_reimbursements_bank_details, unless: :payee_moved

  after_save :move_payee_to_own_email, if: :saved_change_to_email?
  after_update :check_pretix_login, if: :saved_change_to_email?

  # Given to accounts with no address (the imports) or about to be merged away (absorb).
  PLACEHOLDER_EMAIL = /\A(unknown|temp)_.*@bedlamtheatre\.co\.uk\z/i

  # The People screen flags the payee too: Honeybadger stays quiet about an open fault.
  class PayeeEmailNotMoved < StandardError
    def initialize = super("An account changed address and its payee kept the old one")
  end

  # Set by absorb: without its link, the merged account could match someone else's payee by email.
  attr_accessor :payee_moved
  before_destroy { CachedDuplicate.where(user1_id: id).or(CachedDuplicate.where(user2_id: id)).delete_all }

  has_one :marketing_creatives_profile, class_name: "MarketingCreatives::Profile", dependent: :restrict_with_error

  has_one  :membership_card, dependent: :destroy
  delegate :card_number, to: :membership_card, allow_nil: true
  accepts_nested_attributes_for :membership_card, reject_if: :all_blank, allow_destroy: true

  has_many :team_membership, class_name: "TeamMember", dependent: :restrict_with_error
  has_many :shows, through: :team_membership, source: :teamwork, source_type: "Show"
  has_many :staffing_jobs, class_name: "Admin::StaffingJob", dependent: :restrict_with_error
  has_many :staffings, through: :staffing_jobs, source: :staffable, source_type: "Admin::Staffing"
  has_many :admin_maintenance_debts, class_name: "Admin::MaintenanceDebt", dependent: :restrict_with_error
  has_many :admin_staffing_debts, class_name: "Admin::StaffingDebt", dependent: :restrict_with_error
  has_many :admin_debt_notifications, class_name: "Admin::DebtNotification", dependent: :destroy
  has_many :maintenance_credits, class_name: "MaintenanceCredit", dependent: :restrict_with_error
  # The news pages print the author's name, so an article cannot lose its author.
  has_many :news, foreign_key: :author_id, inverse_of: :author, dependent: :restrict_with_error

  has_many :group_licences, dependent: :destroy
  has_many :groups, -> { merge(GroupLicence.active) }, through: :group_licences
  def roles
    groups
  end

  has_one_attached :avatar

  normalizes :email, with: lambda { |email|
    return nil if email.nil?

    normalized = email.strip.downcase
    if normalized.match?(/^s\d{7}@sms\.ed\.ac\.uk$/)
      normalized.sub("@sms.ed.ac.uk", "@ed.ac.uk")
    else
      normalized
    end
  }
  normalizes :first_name, :last_name, :username, with: ->(name) { name&.strip }
  normalizes :associate_id, with: ->(id) { id&.strip&.upcase }

  scope :order_by_last_name_first, -> { order(:last_name, :first_name) }
  scope :search_by_name, ->(q) { where("CONCAT(first_name, ' ', last_name) LIKE ?", "%#{q}%") }

  scope :in_group, ->(group) {
      group = Group.resolve(group)
      joins(:group_licences).where(group_licences: { group_id: group.id }).merge(GroupLicence.active)
  }

  scope :without_group, ->(group) {
      group = Group.resolve(group)
      left_outer_joins(:group_licences).where(group_licences: { group_id: group.id }).merge(GroupLicence.active).where(group_licences: { id: nil })
  }

  scope :with_role, ->(group) { in_group(group) }
  scope :without_role, ->(group) { without_group(group) }

  # Also change the method 'consented'
  def self.not_consented
    where(consented: Date.current.advance(years: -100)..Date.current.advance(years: -1))
  end

  def pending_email = (unconfirmed_email.presence unless confirmation_period_expired?)

  def confirm_pending_email(token)
    with_lock { pending_email && token == confirmation_token && confirm }
  rescue ActiveRecord::RecordNotUnique
    errors.add(:email, :taken)
    false
  end

  def stop_pending_email! = with_lock { update!(unconfirmed_email: nil) }

  def email_change_requested? = saved_change_to_confirmation_token? && pending_email.present?

  # A non-string token (?token[]=x) would raise inside MessageVerifier.
  def self.find_by_profile_completion_token(token)
    return unless token.is_a?(String)

    where(profile_completed_at: nil).find_by_token_for(:profile_completion, token)
  end

  def self.ransackable_attributes(auth_object = nil)
    attributes = %w[first_name last_name full_name]
    attributes += %w[bio email public_profile student_id associate_id member_id] if auth_object.can?(:read, User)
    attributes += %w[activation_state consented email ever_activated phone_number username sign_in_count] if auth_object.can?(:manage, User)

    attributes
  end

  # Public lists can be searched through their users, so these would let a guest test for a
  # member's groups, debts or contact details.
  def self.ransackable_associations(auth_object = nil)
    return [] unless auth_object&.can?(:read, User)

    [ "admin_debt_notifications", "admin_maintenance_debts", "admin_staffing_debts", "marketing_creatives_profile", "groups", "shows", "staffing_jobs", "staffings", "versions" ]
  end

  def ability
    @ability ||= Ability.new(self)
  end

  delegate :can?, :cannot?, to: :ability

  # Returns the name if present, and the email if the user has the permission.
  # Can also be the current_ability instead of the current_user.
  # Should be your primary option of displaying a name
  def name(current_user = nil)
    if current_user.present? && current_user.can?(:show, self)
      name_or_email
    else
      name_or_default
    end
  end

  # Returns true if the users first_name and last_name are set.
  def name?
    first_name.present? && last_name.present?
  end

  # A quick way of getting the user's full name.
  def name_or_default
    return full_name unless full_name.blank?

    "No Name Set"
  end

  def full_name
    "#{first_name} #{last_name}".strip
  end

  # A quick way to get the user's full name, if they have a name, or their email.
  # Does not check for permissions.
  def name_or_email
    return name_or_default if name?

    email
  end

  def calendar_email_for_invites
    calendar_email.presence || email
  end

  # Ensures that all phone numbers begin with +44 and don't have any spaces in.
  def unify_numbers
    return unless phone_number

    self.phone_number = phone_number.gsub(/\s/, "")

    if phone_number[0] == "0"
      phone_number[0] = "+44"
    end
  end

  ransacker :full_name, formatter: proc { |v| v.downcase } do |parent|
    # Alternative
    # Arel.sql("CONCAT_WS(' ', users.first_name, users.last_name)")
    Arel::Nodes::NamedFunction.new("LOWER",
      [ Arel::Nodes::NamedFunction.new("concat_ws",
        [ Arel::Nodes::SqlLiteral.new("' '"), parent.table[:first_name], parent.table[:last_name] ]) ])
  end

  # Combined ransacker for searching both student_id and associate_id
  ransacker :member_id, formatter: proc { |v| v.to_s.upcase } do |parent|
    Arel::Nodes::NamedFunction.new("UPPER",
      [ Arel::Nodes::NamedFunction.new("COALESCE",
        [ Arel::Nodes::NamedFunction.new("concat_ws",
          [ Arel::Nodes::SqlLiteral.new("' '"), parent.table[:student_id], parent.table[:associate_id] ]),
          Arel::Nodes::SqlLiteral.new("''") ]) ])
  end

  ##
  # Creates a new user using the given params (e.g):
  #   User.new_user(params[:user])
  #
  # Generates a random password for the user if none is given.
  #
  # Will not save the new user.
  ##
  def self.new_user(params)
    user = User.new(params)

    unless user.password
      password_length = 6
      password = Devise.friendly_token.first(password_length)

      user.password = password
    end

    user
  end

  ##
  # Debt
  ##

  # The current and upcoming function share code, so please check them both if you change things.
  def debt_causing_maintenance_debts(on_date = Date.current)
    admin_maintenance_debts.unfulfilled_before_date(on_date)
  end

  def upcoming_maintenance_debts(from_date = Date.current)
    admin_maintenance_debts.unfulfilled_after_date(from_date)
  end

  def debt_causing_staffing_debts(on_date = Date.current)
    admin_staffing_debts.unfulfilled_before_date(on_date)
  end

  def upcoming_staffing_debts(from_date = Date.current)
    admin_staffing_debts.unfulfilled_after_date(from_date)
  end

  def debt_message_suffix(on_date = Date.current)
    in_maintenance_debt = debt_causing_maintenance_debts(on_date).any?
    in_staffing_debt = debt_causing_staffing_debts(on_date).any?

    if in_maintenance_debt && in_staffing_debt
      "in staffing and maintenance debt"
    elsif in_maintenance_debt
      "in maintenance debt"
    elsif in_staffing_debt
      "in staffing debt"
    else
      "not in debt"
    end
  end

  # Returns true if the user is in debt
  # Rename to in debt?
  def in_debt(on_date = Date.current)
    debt_causing_maintenance_debts(on_date).any? || debt_causing_staffing_debts(on_date).any?
  end

  def self.in_debt(on_date = Date.current)
    where(id: Admin::MaintenanceDebt.unfulfilled_before_date(on_date).select(:user_id))
      .or(where(id: Admin::StaffingDebt.unfulfilled_before_date(on_date).select(:user_id)))
      .distinct
  end

  # returns users who have been sent a notification since the given date
  def self.notified_since(date)
    includes(:admin_debt_notifications).where("admin_debt_notifications.sent_on > ?", date).references(:admin_debt_notifications).distinct
  end

  # Note: This function does not have any regard for permissions.
  def team_memberships(public_only)
    query = team_membership.where(teamwork_type: "Event")
                          .joins("INNER JOIN events ON events.id = team_members.teamwork_id")
                          .preload(teamwork: [ :venue, :season, { image_attachment: :blob } ])

    results = query.to_a

    if public_only
      results = results.select { |tm| tm.teamwork.is_public }
    end

    results.sort_by { |tm| tm.teamwork.start_date || Date.current }
  end

  # Set while a MaintenanceSession persists a batch of credits, so each user reallocates once
  # rather than once per credit (MaintenanceSession#reallocate_attendee_debts_once).
  thread_mattr_accessor :suppress_maintenance_reallocation, instance_accessor: false

  # Pairs the soonest reallocatable debts with credits and unlinks the rest.
  def reallocate_maintenance_debts
    return if self.class.suppress_maintenance_reallocation

    debts = reallocatable(admin_maintenance_debts, :maintenance_credit)
    credits = maintenance_credits
              .includes(:maintenance_debt)
              .where(admin_maintenance_debts: { id: [ nil ] + debts.map(&:id) })
              .to_a
    pair_debts(debts, credits, :maintenance_credit)
  end

  # Pairs the soonest reallocatable debts with staffing jobs and unlinks the rest.
  def reallocate_staffing_debts
    debts = reallocatable(admin_staffing_debts, :admin_staffing_job)
    jobs = staffing_jobs
           .includes(:staffing_debt)
           .where(admin_staffing_debts: { id: [ nil ] + debts.map(&:id) })
           # counts_towards_debt? cannot be eager loaded (polymorphic staffable), so this runs per job.
           .select(&:counts_towards_debt?)
    pair_debts(debts, jobs, :admin_staffing_job)
  end

  ##
  # Merging Users
  ##

  def staffing_jobs_unlinked_count
    staffing_jobs.unassociated.count
  end

  def staffing_debts_unlinked_count
    admin_staffing_debts.where(admin_staffing_job_id: nil, state: :normal).count
  end

  def maintenance_debts_unlinked_count
    admin_maintenance_debts.where(maintenance_credit_id: nil, state: :normal).count
  end

  def maintenance_credits_unlinked_count
    maintenance_credits.left_joins(:maintenance_debt).where(admin_maintenance_debts: { id: nil }).count
  end

  def overlapping_team_memberships_with(other_user)
    team_membership.where(
      teamwork_type: other_user.team_membership.select(:teamwork_type),
      teamwork_id: other_user.team_membership.select(:teamwork_id)
    ).count
  end

  # Counts for the merge preview modal.
  def merge_stats_as_source(target_user)
    overlaps = target_user.overlapping_team_memberships_with(self)

    {
      team_memberships: {
        total: team_membership.count,
        overlapping: overlaps
      },
      staffing_jobs: {
        total: staffing_jobs.count,
        unlinked: staffing_jobs_unlinked_count
      },
      staffing_debts: {
        total: admin_staffing_debts.count,
        unlinked: staffing_debts_unlinked_count
      },
      maintenance_debts: {
        total: admin_maintenance_debts.count,
        unlinked: maintenance_debts_unlinked_count
      },
      maintenance_credits: {
        total: maintenance_credits.count,
        unlinked: maintenance_credits_unlinked_count
      },
      groups: groups.pluck(:name)
    }
  end

  KEEPABLE_FIELDS = {
    "name" => %i[first_name last_name], "email" => %i[email], "phone_number" => %i[phone_number],
    "student_id" => %i[student_id], "associate_id" => %i[associate_id]
  }.freeze

  # Merges source_user into this user and destroys it. keep_from_source names the fields to copy
  # from the source (name, email, phone_number, student_id, associate_id, avatar).
  # Returns { success:, errors:, transferred: }.
  def absorb(source_user, keep_from_source: [])
    return { success: false, errors: [ "Cannot merge user into itself" ] } if source_user&.id == id
    return { success: false, errors: [ "Source user not found" ] } if source_user.nil?

    transferred = {
      team_members: 0,
      staffing_jobs: 0,
      maintenance_debts: 0,
      staffing_debts: 0,
      debt_notifications: 0,
      maintenance_credits: 0,
      groups: []
    }

    ActiveRecord::Base.transaction do
      # Both can match by email, so before either email moves.
      own_payee, source_payee = reimbursements_payee, source_user.reimbursements_payee
      source_login = source_user.pretix_login
      # Linked first, so that it follows our address.
      update_column(:reimbursements_person_id, own_payee.id) if own_payee
      park_source_email = -> { source_user.update_column(:email, "temp_#{SecureRandom.hex(8)}@bedlamtheatre.co.uk") }

      keep_from_source.each do |field|
        KEEPABLE_FIELDS.fetch(field.to_s, []).each { |attr| public_send("#{attr}=", source_user.public_send(attr)) }
      end
      # Taking the source's email, or one that normalises to ours (sms.ed.ac.uk vs ed.ac.uk),
      # would fail uniqueness on save, so move it aside first.
      park_source_email.call if keep_from_source.include?("email") || source_user.email == email
      skip_reconfirmation!
      save! if changed?

      # Replace our unknown_ placeholder email with the source's real one.
      unless keep_from_source.include?("email")
        target_has_unknown = email.match?(/^unknown_.*@bedlamtheatre\.co\.uk$/)
        source_has_unknown = source_user.email.match?(/^unknown_.*@bedlamtheatre\.co\.uk$/)

        if target_has_unknown && !source_has_unknown
          source_email = source_user.email
          # Skip when a third user already holds the normalised email.
          unless User.where.not(id: [ id, source_user.id ]).exists?(email: source_email)
            park_source_email.call
            skip_reconfirmation!
            update!(email: source_email)
          end
        end
      end

      source_user.team_membership.each do |tm|
        existing = team_membership.find_by(teamwork_type: tm.teamwork_type, teamwork_id: tm.teamwork_id)
        if existing
          unless existing.position.include?(tm.position)
            existing.update!(position: "#{existing.position} / #{tm.position}")
          end
          tm.destroy!
        else
          tm.update!(user_id: id)
          transferred[:team_members] += 1
        end
      end

      transferred[:staffing_jobs] = source_user.staffing_jobs.update_all(user_id: id)

      transferred[:maintenance_debts] = source_user.admin_maintenance_debts.update_all(user_id: id)
      transferred[:staffing_debts] = source_user.admin_staffing_debts.update_all(user_id: id)

      transferred[:debt_notifications] = source_user.admin_debt_notifications.update_all(user_id: id)

      transferred[:maintenance_credits] = source_user.maintenance_credits.update_all(user_id: id)

      transfer_authorship_from(source_user)

      if own_payee.nil? && source_payee
        source_user.update_column(:reimbursements_person_id, nil)
        source_user.payee_moved = true
        update_column(:reimbursements_person_id, source_payee.id)
        move_payee_to_own_email
      end

      source_user.group_licences.each do |licence|
        # Never absorb Admin. Stopping non-admins absorbing admins belongs in CanCanCan.
        next if licence.group.name == "Admin"
        if in_group?(licence.group)
          # If the user is in the group already, we don't want a duplicate,
          # so revoke the other.
          next unless licence.revoke
        else
          transferred[:groups] << licence.group.name
        end

        licence.update!(user_id: id)
      end

      if marketing_creatives_profile.nil? && source_user.marketing_creatives_profile.present?
        source_user.marketing_creatives_profile.update!(user_id: id)
      else
        source_user.marketing_creatives_profile&.destroy
      end

      if source_user.avatar.attached? && (keep_from_source.include?("avatar") || !avatar.attached?)
        avatar.attach(source_user.avatar.blob)
      end

      reallocate_maintenance_debts
      reallocate_staffing_debts

      take_shop_account_from(source_user, source_login)

      # Reload to drop the associations that were just moved.
      source_user.reload.destroy!
    end

    { success: true, transferred: transferred }
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotDestroyed => e
    { success: false, errors: [ e.message ] }
  end

  ##
  # Duplicate Detection
  ##

  def years_active = self.class.bulk_years_active_for([ id ]).fetch(id, [])

  # True when a year of ours is within 4 years of one of theirs. years_active_cache avoids
  # repeated queries.
  def years_overlap?(other_user, years_active_cache: nil)
    my_years = years_active_cache ? years_active_cache[id] : years_active
    their_years = years_active_cache ? years_active_cache[other_user.id] : other_user.years_active
    my_years ||= []
    their_years ||= []
    return true if my_years.empty? || their_years.empty? # No data = assume possible match

    my_years.any? { |y| their_years.any? { |ty| (y - ty).abs <= 4 } }
  end

  # Starting years of the academic years (September to August) in which each user had an event,
  # e.g. [2022, 2023] for 22/23 and 23/24: { user_id => [year, ...] }, in one query.
  def self.bulk_years_active_for(user_ids)
    return {} if user_ids.empty?

    event_data = TeamMember.where(user_id: user_ids, teamwork_type: "Event")
                           .joins("INNER JOIN events ON events.id = team_members.teamwork_id")
                           .pluck(:user_id, "events.start_date", "events.end_date")

    result = Hash.new { |h, k| h[k] = Set.new }
    event_data.each do |user_id, start_date, end_date|
      next unless start_date && end_date
      result[user_id] << ApplicationController.helpers.date_to_academic_year(start_date)
      result[user_id] << ApplicationController.helpers.date_to_academic_year(end_date)
    end

    result.transform_values { |years| years.to_a.sort }
  end

  def mark_not_duplicate(other_user)
    ids = not_duplicate_user_ids || []
    ids << other_user.id unless ids.include?(other_user.id)
    update!(not_duplicate_user_ids: ids)
  end

  # The mark may be on either user.
  def marked_not_duplicate?(other_user)
    (not_duplicate_user_ids || []).include?(other_user.id) ||
      (other_user.not_duplicate_user_ids || []).include?(id)
  end

  # Potential duplicate pairs, in three buckets:
  #   same_id: same student_id, associate_id or equivalent sms email (definite duplicates)
  #   fuzzy_name_overlapping / fuzzy_name_non_overlapping: same last name, fuzzy first name,
  #     split by whether their years of activity overlap
  # The fuzzy_both buckets (fuzzy on both names) come from cached_duplicates, which
  # RefreshFuzzyBothDuplicatesJob fills because that scan is O(n²); Admin::DuplicatesController sets them.
  # Each fuzzy pair carries years_active_cache so views need not re-query.
  def self.find_potential_duplicates
    duplicates = { same_id: [], fuzzy_name_overlapping: [], fuzzy_name_non_overlapping: [] }

    %i[student_id associate_id].each do |column|
      values = shared_values(column)
      users_by_value = where(column => values).group_by(&column)
      values.each do |value|
        duplicates[:same_id] << { users: users_by_value[value], match_type: column, id_value: value }
      end
    end

    # s1234567@sms.ed.ac.uk is s1234567@ed.ac.uk: legacy records predate the normalisation.
    sms_email_users = unscoped.where("email LIKE ?", "%@sms.ed.ac.uk").to_a
    sms_email_users.each do |sms_user|
      normalized_email = sms_user.email.sub("@sms.ed.ac.uk", "@ed.ac.uk")
      counterpart = find_by(email: normalized_email)
      next unless counterpart
      next if sms_user.marked_not_duplicate?(counterpart)
      duplicates[:same_id] << { users: [ sms_user, counterpart ], match_type: :email, id_value: normalized_email }
    end

    duplicate_last_names = shared_values(:last_name)

    if duplicate_last_names.any?
      all_users = where(last_name: duplicate_last_names).to_a
      users_by_last_name = all_users.group_by { |u| u.last_name.downcase }

      all_user_ids = all_users.map(&:id)
      years_active_cache = bulk_years_active_for(all_user_ids)

      duplicate_last_names.each do |ln|
        users = users_by_last_name[ln.downcase]
        users.combination(2).each do |u1, u2|
          next if u1.marked_not_duplicate?(u2)
          next unless StringSimilarity.fuzzy_name_match?(u1.first_name, u2.first_name)

          bucket = u1.years_overlap?(u2, years_active_cache: years_active_cache) ? :fuzzy_name_overlapping : :fuzzy_name_non_overlapping
          duplicates[bucket] << { users: [ u1, u2 ], years_active_cache: years_active_cache }
        end
      end
    end

    duplicates
  end

  # unscoped: the default ORDER BY clashes with GROUP BY in MySQL.
  private_class_method def self.shared_values(column)
    unscoped.where.not(column => [ nil, "" ]).group(column).having("COUNT(*) > 1").pluck(column)
  end

  def leave_group(group)
    group = Group.resolve(group)
    group_licences.where(group: group).each do |licence|
      licence.revoke
    end
  end

  def in_group?(group)
    group = Group.resolve(group)
    groups.where(id: group.id).exists?
  end

  # Facts read from the group, NOT permissions: they drive mailing lists, the membership report and
  # the annual archive, so a grid checkbox on another group must not make its holders members.
  # A life member is not a member here; only pretix treats them as one
  # (Pretix::MembershipSync::ENTITLING_ROLES).
  def member?
    in_group?(:member)
  end

  def committee?
    in_group?("Committee")
  end

  # Admin is the one group Ability reads directly (can :manage, :all); everything else is the grid.
  def admin?
    in_group?("Admin")
  end

  def activate
    group = Group.resolve(:member)
    GroupLicence.create!(group: group, user: self) unless in_group?(group)
  end

  # If you change this, you must also update the scope.
  def consented?
    # Check if the user has consented less than a year ago.
    consented&.after?(Date.current.advance(years: -1))
  end

  def profile_complete?
    profile_completed_at.present?
  end

  def complete_profile!
    # Reset salt to invalidate any existing tokens
    update!(profile_completed_at: Time.current, consented: Date.current, profile_completion_salt: SecureRandom.hex(8))
  end

  def profile_completion_token = generate_token_for(:profile_completion)

  def send_welcome_email
    UsersMailer.welcome_email(self).deliver_later unless email.ends_with?("@bedlamtheatre.co.uk")
  end

  def ensure_calendar_token!
    return if calendar_token.present?
    update_column(:calendar_token, SecureRandom.base58(24))
  end

  # What the ticket shop knows this account by. It never moves, so a new address keeps the orders.
  def pretix_login = pretix_login_id || email

  private

  def keep_pretix_login
    return if pretix_login_id

    if email_was.present? && !email_was.match?(PLACEHOLDER_EMAIL)
      self.pretix_login_id = email_was
    elsif User.exists?(pretix_login_id: email)
      # The address once belonged to someone whose shop account still answers to it.
      self.pretix_login_id = "user-#{SecureRandom.uuid}"
    end
  end

  # Two shop accounts cannot be merged, so only when we have none.
  def take_shop_account_from(source_user, login)
    account = source_user.pretix_customer_identifier
    return if pretix_customer_identifier || login.match?(PLACEHOLDER_EMAIL)
    return unless account || pretix_login_id&.start_with?("user-")

    source_user.update_columns(pretix_login_id: nil, pretix_customer_identifier: nil)
    update_columns(pretix_login_id: login, pretix_customer_identifier: account)
  end

  def check_pretix_login
    id = self.id
    ActiveRecord.after_all_transactions_commit { Pretix::CheckLoginJob.enqueue_for(id) }
  end

  # As PersonLink resolves it: the stored link, then an email match no other account holds.
  protected def reimbursements_payee
    return reimbursements_person if reimbursements_person || email.blank?

    match = Reimbursements::Person.find_by(email: email)
    match unless match&.held_by_another?(self)
  end

  # The stored link only: a payee that merely matches the old address may be someone else's.
  # One payee per address, so a taken one stays put: refusing would block the account change, and
  # merging would join two people's claims and bank details.
  def move_payee_to_own_email
    payee = reimbursements_person
    return if payee.nil? || email.match?(PLACEHOLDER_EMAIL)

    payee.email = email
    payee.save!(validate: false) # imported payees can have no name; the unique index is the check
  rescue ActiveRecord::RecordNotUnique
    payee.restore_attributes
    ActiveRecord.after_all_transactions_commit do
      log_and_notify("Payee #{payee.id} kept its address when account #{id} changed", PayeeEmailNotMoved.new,
                     context: { user_id: id, payee_id: payee.id })
    end
  end

  # Only a change of address waits for a link: imports and admins make accounts for people.
  def confirmation_required? = false

  def postpone_email_change?
    super && !same_mailbox?(email_in_database, email)
  end

  # sms.ed.ac.uk and ed.ac.uk, which older accounts still tell apart.
  def same_mailbox?(one, other)
    self.class.normalize_value_for(:email, one) == self.class.normalize_value_for(:email, other)
  end

  # The remember-me cookie carries remember_token, which outlives the password.
  def forget_remembered_browsers
    self.remember_token = self.remember_created_at = nil
  end

  # A new password shuts out whoever asked for the change; a direct change of address replaces it.
  def cancel_pending_email
    return if confirmation_token_changed? # asked for in this save

    self.unconfirmed_email = nil if email_changed? || encrypted_password_changed?
  end

  def send_email_changed_notification?
    super && !email_before_last_save.match?(PLACEHOLDER_EMAIL)
  end

  # Devise's hook
  def after_confirmation
    old_email = email_before_last_save
    send_devise_notification(:email_changed, to: old_email) unless old_email.match?(PLACEHOLDER_EMAIL)
  end

  # Devise mails inside the save: a refused address would undo it, or answer 500 once it is done.
  def send_devise_notification(notification, *args)
    return super unless %i[email_changed confirmation_instructions].include?(notification)

    ActiveRecord.after_all_transactions_commit do
      super
    rescue StandardError => e
      log_and_notify("Could not send #{notification} for account #{id}: #{e.class}", e, context: { user_id: id })
    end
  end

  # News would block the source's deletion; the rest would lose their name with it.
  def transfer_authorship_from(source_user)
    { News => %i[author_id], Opportunity => %i[creator_id approver_id], MassMail => %i[sender_id],
      FaultReport => %i[reported_by_id fixed_by_id] }.each do |model, columns|
      columns.each { |column| model.where(column => source_user.id).update_all(column => id) }
    end
  end

  # Future debts, plus past ones still unfulfilled, soonest first.
  def reallocatable(debts, link)
    debts.includes(link).where("due_by >= ?", Date.current)
         .or(debts.includes(link).where(link => nil))
         .where(state: :normal).order(due_by: :asc).to_a
  end

  # The i-th debt takes the i-th fulfilment; debts past the last one are unlinked.
  def pair_debts(debts, fulfilments, link)
    ActiveRecord::Base.transaction do
      debts.each_with_index do |debt, i|
        next if debt.public_send(link) == fulfilments[i]

        debt.class.where(id: debt.id).update_all("#{link}_id" => fulfilments[i]&.id)
      end
    end
  end

  def erase_reimbursements_bank_details
    reimbursements_payee&.payment_details&.destroy!
  end

  def ensure_profile_completion_salt
    self.profile_completion_salt ||= SecureRandom.hex(8)
  end

  def extract_student_id_from_email
    return unless email.present?
    if email.match?(/\A(s\d{7})@ed\.ac\.uk\z/i)
      self.student_id = email.match(/\A(s\d{7})@ed\.ac\.uk\z/i)[1].downcase
    end
  end
end
