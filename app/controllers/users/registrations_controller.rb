class Users::RegistrationsController < Devise::RegistrationsController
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
end
