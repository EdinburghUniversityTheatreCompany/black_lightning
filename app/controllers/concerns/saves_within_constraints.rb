# Another request can save the twin, or delete the parent, after the validations ran.
module SavesWithinConstraints
  private

  # Returns the block's result, or false with an error on the record.
  def save_within_constraints(record)
    yield
  rescue ActiveRecord::RecordNotUnique => e
    record.errors.add(:base, not_unique_message(e))
    false
  rescue ActiveRecord::InvalidForeignKey
    record.errors.add(:base, "Something chosen in this form has been deleted since you opened it. Reload the page and choose again.")
    false
  end

  def not_unique_message(error)
    if error.message.include?("teamwork_and_user")
      "Cannot add the same person as a team member more than once."
    else
      "The same details were saved a moment ago, perhaps by a double click. Check for them before you save again."
    end
  end
end
