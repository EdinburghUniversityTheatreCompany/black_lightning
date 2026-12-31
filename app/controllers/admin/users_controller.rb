##
# Admin controller for User management.
##
class Admin::UsersController < AdminController
  include GenericController
  include Admin::GroupLicencesSearchIndex

  load_and_authorize_resource except: [ :autocomplete_list ]
  skip_load_resource only: [ :create ]
  skip_authorize_resource only: [ :groups ]

  ##
  # Overrides load_index_resources
  ##

  ##
  # GET /admin/users/1
  ##
  def show
    @title = @user.name(current_user)

    @team_memberships = @user.team_memberships(false)
    @link_to_admin_events = true

    @header_badges = helpers.user_profile_labels_for(@user)

    super
  end

  def groups
    authorize! :index, GroupLicence

    @group_licences = ransack_licences(@user.group_licences)

    @title = "Groups for #{@user.full_name}"

    respond_to_search
  end

  ##
  # POST /admin/users
  ##
  def create
    # The user model has a special 'new' method that auto-generates a password if left blank.
    @user = User.new_user(create_params)

    super
  end

  def update
    if own_account?
      return ask_for_current_password if changes_own_login? && !current_password_given?
    else
      # An admin's correction applies at once: it is how people who lost their old address are helped.
      @user.skip_reconfirmation!
    end

    super
  end

  def reset_password
    @user.send_reset_password_instructions

    redirect_back fallback_location: admin_user_url(@user), flash: { success: "Password reset instructions sent." }
  end

  def merge
    @title = "Merge User Into #{@user.name_or_email}"
    @source_user = User.find_by(id: params[:source_user_id])
  end

  def absorb
    @source_user = User.find(params[:source_user_id])
    authorize! :absorb, @source_user
    keep_from_source = params.fetch(:field_choice, {}).to_unsafe_h.filter_map { |field, side| field if side == "source" }
    result = @user.absorb(@source_user, keep_from_source: keep_from_source)

    if result[:success]
      @success_message = "Successfully merged #{@source_user.name_or_email} into #{@user.name_or_email}"
      respond_to do |format|
        format.turbo_stream
        format.html do
          flash[:success] = @success_message
          redirect_to admin_user_url(@user)
        end
      end
    else
      @error_message = result[:errors].join(", ")
      respond_to do |format|
        format.turbo_stream { render "absorb_error" }
        format.html do
          flash[:error] = @error_message
          redirect_back fallback_location: admin_user_url(@user)
        end
      end
    end
  end

  def autocomplete_list
    authorize! :autocomplete, User

    page = [ params[:page].to_i, 1 ].max # First page is always 1.

    per_page = 30 # Adjust the number of items per page as needed

    # Ransack query should take care of the filtering.
    @users = base_index_ransack_query

    @users = @users.in_group(:member) if params[:show_non_members] != "1"

    # The merge picker leaves out the target.
    @users = @users.where.not(id: params[:exclude_id]) if params[:exclude_id].present?

    @users = @users.reorder(:first_name, :last_name).page(page).per(per_page)

    items = @users.select([ "id", :first_name, :last_name ]).map do |user|
      { id: user.id, text: user.name_or_default }
    end

    total_count = @users.total_count

    render json: { results: items, pagination: { total_count: total_count, more: total_count > per_page * page } }
  end

  ##
  # GET /admin/users/activate
  ##
  def activate
    authorize! :create, User

    @user = User.new
    @title = "Activate Members"
  end

  ##
  # POST /admin/users/activate
  ##
  def create_activation
    authorize! :create, User

    @user = User.new_user(activation_user_params)
    @user.activate if params[:user][:is_member] == "1"

    if @user.save
      @user.send_welcome_email
      helpers.append_to_flash(:success, "User created and profile completion email sent to #{@user.email}")
      redirect_to activate_admin_users_path
    else
      @title = "Activate Members"
      render :activate, status: :unprocessable_entity
    end
  end

  private

  def permitted_params
    perm_params = %i[email password password_confirmation remember_me first_name last_name
                     phone_number card_number public_profile bio avatar username student_id associate_id calendar_email]

    password = params.dig(:user, :password)
    password_confirmation = params.dig(:user, :password_confirmation)

    # Don't assign a blank or unchanged password. Leaving it out of the permit list, rather than
    # deleting it from params, keeps the live params intact for form re-renders.
    drop_password = password.blank? || (@user&.persisted? && @user.valid_password?(password))
    perm_params.delete(:password) if drop_password

    # An orphan confirmation would fail Devise's confirmation validation.
    # On your own page it should: there it catches a mistyped password.
    perm_params.delete(:password_confirmation) if drop_password || (password_confirmation.blank? && !own_account?)

    perm_params.push(group_ids: []) if current_user.admin?

    perm_params
  end

  def own_account? = @user == current_user

  # Reads what #update will save. Normalised, or an old sms.ed.ac.uk address would count as a change.
  def changes_own_login?
    submitted = update_params
    return true if submitted.key?(:password)

    submitted.key?(:email) &&
      User.normalize_value_for(:email, submitted[:email]) != User.normalize_value_for(:email, current_user.email)
  end

  def current_password_given? = current_user.valid_password?(params.dig(:user, :current_password).to_s)

  def ask_for_current_password
    @title = edit_title
    submitted = update_params
    # Assigning group_ids to a saved record writes them at once.
    @user.assign_attributes(submitted.except(:group_ids, :avatar))
    @user.validate
    @user.errors.add(:current_password, params.dig(:user, :current_password).present? ? "is not right" : "is needed to change your email or password")
    # The browser empties these fields.
    @user.errors.add(:password, "was not saved. Enter your new password again") if submitted.key?(:password)
    @user.errors.add(:avatar, "was not saved. Choose your picture again") if submitted[:avatar].present?
    render :edit, status: :unprocessable_entity
  end

  def on_update_success
    super
    return unless own_account?

    helpers.append_to_flash(:success, helpers.email_change_notice(@user)) if @user.email_change_requested?
    # A new password ends the session that set it.
    bypass_sign_in(@user) if @user.saved_change_to_encrypted_password?
  end

  def order_args
    [ "last_name asc", "first_name asc" ]
  end

  # TEST
  def base_index_database_query
    return super.in_group(:member) if params[:show_non_members] != "1"

    super
  end

  def on_create_success
    super

    @user.send_welcome_email
  end

  def activation_user_params
    params.require(:user).permit(:email, :first_name, :last_name, :student_id, :associate_id)
  end
end
