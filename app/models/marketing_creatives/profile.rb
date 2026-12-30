# == Schema Information
#
# Table name: marketing_creatives_profiles
# Database name: primary
#
#  id         :bigint           not null, primary key
#  about      :text(16777215)
#  approved   :boolean
#  contact    :text(16777215)
#  name       :string(255)
#  url        :string(255)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer
#
# Indexes
#
#  index_marketing_creatives_profiles_on_name     (name) UNIQUE
#  index_marketing_creatives_profiles_on_url      (url) UNIQUE
#  index_marketing_creatives_profiles_on_user_id  (user_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
class MarketingCreatives::Profile < ApplicationRecord
  validates :name, :url, length: { maximum: 255 }
  validates :about, :contact, length: { maximum: 16777215 }
  validates :name, :about, :contact, :url, presence: true
  validates :user, :name, :url, uniqueness: { case_sensitive: false }, allow_nil: true

  validate :one_entry_per_category

  acts_as_url :name

  has_many :category_infos, class_name: "MarketingCreatives::CategoryInfo", dependent: :restrict_with_error
  has_many :categories, through: :category_infos
  accepts_nested_attributes_for :category_infos, reject_if: :all_blank, allow_destroy: true

  belongs_to :user, optional: true

  normalizes :name, :url, with: ->(value) { value&.strip }

  def to_param
    url
  end

  def self.ransackable_attributes(auth_object = nil)
    [ "about", "approved", "contact", "name", "url", "user_id" ]
  end

  def self.ransackable_associations(auth_object = nil)
    []
  end

  private

  # CategoryInfo's own check reads the database, so it cannot see two unsaved rows.
  def one_entry_per_category
    # The target, not the association, so validating caches nothing.
    ids = association(:category_infos).target.reject(&:marked_for_destruction?).filter_map(&:category_id)
    errors.add(:base, "Each category can only be added once.") if ids.uniq.size < ids.size
  end
end
