##
# The controller for setting permissions.
##
class Admin::PermissionsController < AdminController
  ACTIONS = %w[read create update delete manage].freeze

  authorize_resource
  before_action :set_models_and_groups
  before_action :load_managed_group, only: %i[group_grid update_group_grid role_grid update_role_grid]
  ##
  # Shows a grid for selecting permissions for each group.
  ##
  def grid
    @title = "Permissions"
  end

  def group_grid
    @groups = [ @group ]
    @title = "Permissions: #{@group.name}"
  end

  def update_group_grid
    save_grid(@group)

    redirect_to permissions_admin_group_url(@group)
  end

  def role_grid
    redirect_to permissions_admin_group_url(@group)
  end

  def update_role_grid
    redirect_to permissions_admin_group_url(@group)
  end

  ##
  # Takes the data posted from the grid and sets the permissions.
  ##
  def update_grid
    @groups.each { |group| save_grid(group) }

    redirect_to admin_permissions_url
  end

  private

  def load_managed_group
    @group = Group.includes(:permissions).find(params[:id])
    return unless Admin::Permission::EXCLUDED_GROUPS.include?(@group.name)

    redirect_to admin_group_path(@group), alert: "Permissions for #{@group.name} are not managed here."
  end

  def save_grid(group)
    models = params["[#{group.name}]"]
    # Skip groups absent from the post: unchecked boxes submit nothing, so a partial
    # load would wipe the group.
    return unless models

    (@models.map(&:name) + @miscellaneous_permission_subject_classes.keys).uniq.each do |model_name|
      Admin::Permission.update_permission(group, model_name, models[model_name]&.keys || [])
    end
  end

  def set_models_and_groups
    @actions = ACTIONS
    @miscellaneous_permission_subject_classes = {
      "Admin::StaffingJob" => { "sign_up_for" => "Sign Up For Staffing" },
      "GroupLicence" => { "view_details" => "See Group Licence Details" },
      "MarketingCreative::Profile" => { "approve" => "Approve or Reject Marketing Creative Profiles" },
      "backend" => { "access" => "Access Backend" },
      "committee" => { "access" => "Access the committee resources page" },
      # Misc-only subjects must be symbols, never a class name: a grid save calls update_permission
      # with only the actions listed here, which deleted the stored manage rows for
      # Admin::Proposals::Proposal on 2026-05-08.
      "proposals" => { "manage_after_submission" => "Manage Proposals (after the submission deadline)",
                       "review" => "Review proposals (after the submission deadline)",
                       "advance_review" => "Review proposals (advance of the submission deadline, temporary)" },
      "reimbursements" => { "access" => "Access the Reimbursements portal (submit and track expenses)" },
      "reimbursements_finance" => { "manage" => "Manage reimbursements finance (People, Review, Batches, Reconcile)" },
      "reports" => { "read" => "Read Reports" },
      # :manage matches any action, so granting manage implies read.
      "climate" => { "read" => "View the climate monitor (crypt temperature / humidity charts)",
                     "manage" => "Configure climate sensors and import readings" },
      "User" => { "view_shows_and_bio" => "View the public part of the user profile (Bio, avatar, and shows)" },
      "Event" => { "add_non_members" => "Add non-members to events, mainly for archiving purposes" }
    }

    @models = (ApplicationRecord.descendants + [ Admin::Debt, Season, Doorkeeper::Application ] - [ MarketingCreatives::CategoryInfo, Admin::Proposals::Proposal, OpportunityRole, Reimbursements::BatchAttempt, Reimbursements::OwnerEndorsement,
                  Reimbursements::Person, Reimbursements::PaymentDetails, Reimbursements::Budget,
                  Reimbursements::BudgetOwner, Reimbursements::BudgetForecast, Reimbursements::BudgetUpdate,
                  Reimbursements::Area, Reimbursements::AreaOwner,
                  Reimbursements::Expense, Reimbursements::Batch, Reimbursements::EusaActual, Reimbursements::ClaimShare,
                  Reimbursements::FinancialYear, Reimbursements::CostCentre, Reimbursements::NominalCode,
                  Climate::Sensor, Climate::Reading, EventOccurrence ]).uniq.sort_by(&:name)

    group_exclude = Admin::Permission::EXCLUDED_GROUPS
    @groups = Group.includes(:permissions).where.not(name: group_exclude).left_joins(:permissions).group(:id).order("COUNT(admin_permissions.id) DESC")
  end
end
