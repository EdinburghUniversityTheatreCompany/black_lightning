module EmailChangeHelper
  def email_change_notice(user)
    "To use your new email address, open the link we sent to #{user.unconfirmed_email}. Until then, keep logging in with #{user.email}."
  end
end
