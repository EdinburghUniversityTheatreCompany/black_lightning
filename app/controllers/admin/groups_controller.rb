class Admin::GroupsController < AdminController
  include GenericController
  include Admin::GroupLicencesSearchIndex

  load_and_authorize_resource

  def show
    @licences = ransack_licences(@group.licences)

    @title = @group.name

    respond_to_search
  end

  def purge_revoke
    if @group.purge :revoke
      helpers.append_to_flash(:success, "All licences have been revoked for the group '#{@group.name}'")
    else
      helpers.append_to_flash(:error, "Something went wrong revoking all licences for the group '#{@group.name}'")
    end

    redirect_to admin_group_url(@group)
  end

  def purge_expire
    if @group.purge :expire
      helpers.append_to_flash(:success, "All licences have been expired for the group '#{@group.name}'")
    else
      helpers.append_to_flash(:error, "Something went wrong expiring all licences for the group '#{@group.name}'")
    end

    redirect_to admin_group_url(@group)
  end

  # Archive moves all users currently on the group to a group labelled with the current academic year.
  # For example 'Members' -> 'Members 23/24'. The new group has no permissions, and the old group keeps all permissions.
  def archive
    if @group.archive(helpers.academic_year_shorthand)
      helpers.append_to_flash(:success, "Archived the group '#{@group.name}'")
    else
      helpers.append_to_flash(:error, "Something went wrong archiving the group '#{@group.name}'")
    end

    redirect_to admin_group_url(@group)
  end

  def destroy
    if @group.destroy
      helpers.append_to_flash(:success, "The group '#{@group.name}' was successfully deleted.")
      redirect_to admin_groups_path
    else
      helpers.append_to_flash(:error, @group.errors.full_messages.join(", "))
      redirect_to admin_group_path(@group)
    end
  end

  private

  def permitted_params
    # Whoever holds a group's parent can add members to it, so a manager who could nest Admin under
    # their own group could join it.
    return [ :name ] unless current_user.admin?

    [ :name, children_attributes: [ :id, :_destroy, :name ], parents_attributes: [ :id, :_destroy, :name ] ]
  end

  def order_args
    [ "name" ]
  end
end
