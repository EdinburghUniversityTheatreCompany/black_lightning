module EmailChangeHelper
  def email_change_notice(user)
    "To use your new email address, open the link we sent to #{user.unconfirmed_email}. Until then, keep logging in with #{user.email}."
  end

  def own_email_hint(user)
    return "If you enter a new address, we send it a link. We use the address once you open that link." unless user.pending_email

    "Waiting for you to open the link we sent to #{user.pending_email}. No email? Enter that address again and we will send a new link. " \
      "Changing your password cancels this."
  end
end
