class Admin::RolesController < AdminController
  include GenericController

  load_resource :role, parent: false, class: "Group"

  def index
    redirect_to admin_groups_url()
  end

  def show
    redirect_to admin_group_url(@role)
  end

  def add_user
    redirect_to add_user_admin_group_url(@role)
  end

  def remove_user
    redirect_to remove_user_admin_group_url(@role)
  end

  def purge
    redirect_to purge_admin_group_url(@role)
  end

  # Archive moves all users currently on the role to a role labelled with the current academic year.
  # For example 'Members' -> 'Members 23/24'. The new role has no permissions, and the old role keeps all permissions.
  def archive
    redirect_to archive_admin_group_url(@role)
  end

  private

  def permitted_params
    [ :name, children_attributes: [ :id, :_destroy, :name ], parents_attributes: [ :id, :_destroy, :name ] ]
  end

  def order_args
    [ "name" ]
  end
end
