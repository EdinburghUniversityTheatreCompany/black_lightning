# New attachments in one form each pass the uniqueness check, as none of them is saved yet.
module DistinctAttachmentNames
  extend ActiveSupport::Concern

  included { validate :attachment_names_are_distinct }

  private

  def attachment_names_are_distinct
    holders = self.class.reflect_on_association(:answers) ? form_rows(self, :answers) : [ self ]
    names = holders.flat_map { |holder| form_rows(holder, :attachments) }.filter_map(&:name)

    # Case and accents folded, as the unique index does. It folds a little more (ß is ss).
    names.group_by { |name| name.unicode_normalize(:nfkd).gsub(/\p{Mn}/, "").downcase }.each_value do |same|
      errors.add(:base, "More than one attachment is called \"#{same.first}\". Give each its own name.") if same.many?
    end
  end

  # The target, not the association, so validating loads nothing.
  def form_rows(record, name) = record.association(name).target.reject(&:marked_for_destruction?)
end
