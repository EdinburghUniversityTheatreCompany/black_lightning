# The edit form here serves only people who cannot open their own admin user page.
class Users::RegistrationsController < Devise::RegistrationsController
  def edit
    return super unless can?(:access, :backend) && current_user.consented?

    flash.keep
    redirect_to edit_admin_user_path(current_user)
  end

  # Devise ignores a refused destroy: it signs the user out and says the account is gone.
  def destroy
    if resource.destroy
      sign_out
      redirect_to after_sign_out_path_for(resource_name), notice: find_message(:destroyed), status: :see_other
    else
      redirect_to edit_user_registration_path, status: :see_other,
                  alert: "Your account was not cancelled. #{resource.errors.full_messages.to_sentence}."
    end
  end

  protected

  # Same layout as the form, or Turbo loses the flash.
  def after_update_path_for(_user) = edit_user_registration_path

  private

  def set_flash_message_for_update(user, _previous)
    return super unless user.email_change_requested?

    flash[:notice] = helpers.email_change_notice(user)
  end
end
