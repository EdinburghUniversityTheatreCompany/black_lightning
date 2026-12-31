# Each mailed link opens a page with a button: mail scanners open links.
class Users::ConfirmationsController < DeviseController
  layout "login"

  # A mistyped address reaches a stranger. Unforced, Devise skips this in its own controllers.
  before_action -> { authenticate_user!(force: true) }, only: %i[show update]
  before_action :load_user_to_stop, only: %i[stop destroy]

  def show
    @title = "Confirm your new email address"
    refuse unless current_user.pending_email && params[:confirmation_token] == current_user.confirmation_token
  end

  def update
    if current_user.confirm_pending_email(params[:confirmation_token])
      finish notice: "Your email address is now #{current_user.email}. Use it the next time you log in."
    else
      refuse current_user.errors.full_messages
    end
  end

  def stop
    @title = "Stop this change"
  end

  def destroy
    @user.stop_pending_email!
    finish notice: "The change is stopped. If you did not ask for it, choose a new password now: " \
                   "someone else may be logged in to your account."
  end

  private

  def refuse(reasons = [])
    reasons = [ "This link is too old, was used already, was replaced or cancelled, or belongs to another account" ] if reasons.empty?
    finish alert: "Your email address was not changed. #{reasons.map { |reason| reason.chomp('.') }.to_sentence}."
  end

  def load_user_to_stop
    @user = User.find_by_token_for(:stop_email_change, params[:token]) if params[:token].is_a?(String)
    return if @user&.pending_email

    finish alert: "No change is waiting any more. If your account has an address that is not yours, " \
                  "write to secretary@bedlamtheatre.co.uk."
  end

  def finish(**flash)
    redirect_to user_signed_in? ? edit_user_registration_path : new_user_session_path, status: :see_other, **flash
  end
end
