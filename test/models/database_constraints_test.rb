require "test_helper"

class DatabaseConstraintsTest < ActiveSupport::TestCase
  test "a licence cannot outlive its group or its user" do
    user = FactoryBot.create(:committee)
    group = user.groups.find_by!(name: "Committee")

    assert_raises(ActiveRecord::InvalidForeignKey) { Group.where(id: group.id).delete_all }
    assert_raises(ActiveRecord::InvalidForeignKey) { User.where(id: user.id).delete_all }

    user.destroy!

    assert_empty GroupLicence.where(user_id: user.id)
  end

  test "deleting an account keeps the opportunities, mail and fault reports it made" do
    user = FactoryBot.create(:user)
    opportunity = FactoryBot.create(:opportunity, creator: user, approver: user)
    mail = FactoryBot.create(:draft_mass_mail, sender: user)
    report = FactoryBot.create(:fault_report, reported_by: user, fixed_by: user)

    user.destroy!

    assert_equal [ nil, nil ], opportunity.reload.values_at(:creator_id, :approver_id)
    assert_equal "Unknown", opportunity.attribution_label
    assert_not opportunity.external?
    assert opportunity.close, "an opportunity without its creator can still be closed"
    assert_nil mail.reload.sender_id
    assert_equal "Unknown", report.reload.reported_by_name
    assert_equal "Unknown", report.fixed_by_name
  end

  test "an account that wrote news is not deleted" do
    article = FactoryBot.create(:news, author: FactoryBot.create(:user))

    assert_not article.author.destroy
    assert_predicate article.author.errors[:base], :present?
  end

  test "a venue with events is not deleted" do
    venue = FactoryBot.create(:show).venue

    assert_not venue.destroy
    assert_predicate venue.errors[:base], :present?
  end

  test "an event with debts is not deleted" do
    %i[staffing_debt maintenance_debt].each do |factory|
      show = FactoryBot.create(:show, team_member_count: 0, picture_count: 0, review_count: 0, feedback_count: 0)
      FactoryBot.create(factory, show: show)

      assert_not show.destroy, factory
      assert_predicate show.errors[:base], :present?, factory
    end
  end

  test "deleting a season keeps its events" do
    season = FactoryBot.create(:season)
    show = FactoryBot.create(:show, season: season)

    Season.where(id: season.id).delete_all

    assert_nil show.reload.season_id
  end

  test "an event slug is taken whatever its case, even past the validation" do
    show = FactoryBot.create(:show)
    twin = FactoryBot.create(:workshop)

    assert_raises(ActiveRecord::RecordNotUnique) { twin.update_column(:slug, show.slug.upcase) }
  end

  test "marketing creatives names differing only in case are refused with a message" do
    category = FactoryBot.create(:marketing_creatives_category)
    twin = FactoryBot.build(:marketing_creatives_category, name: category.name.swapcase)

    assert_not twin.valid?
    assert_predicate twin.errors[:name], :present?
  end

  test "a profile cannot add one marketing category twice in the same form" do
    category = FactoryBot.create(:marketing_creatives_category)
    profile = FactoryBot.build(:marketing_creatives_profile, attach_user: false)
    2.times { profile.category_infos.build(category: category, description: "Posters") }

    assert_not profile.valid?
    assert_includes profile.errors[:base], "Each category can only be added once."
  end

  test "a staffing job refuses an account that no longer exists" do
    job = FactoryBot.create(:staffed_staffing_job)
    gone = FactoryBot.create(:user).tap(&:destroy!)

    assert_not job.update(user_id: gone.id)
    assert_predicate job.errors[:user], :present?
  end
end
