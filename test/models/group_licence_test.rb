require "test_helper"

class GroupLicenceTest < ActiveSupport::TestCase
  setup do
    @admin = users(:admin)
    @user = users(:user)

    @group = groups(:member)
  end

  test "revoke and restore" do
    licence = @user.join_group(@group)
    assert licence.active?
    assert @user.in_group?(@group)

    assert licence.revoke
    assert licence.revoked?
    assert_not licence.active?
    assert_not @user.in_group?(@group)

    assert licence.restore
    assert licence.active?
    assert_not licence.revoked?
    assert @user.in_group?(@group)
  end

  test "expire" do
    licence = @user.join_group(@group)

    assert @user.in_group?(@group)

    assert licence.force_expire
    assert licence.expired?
    assert_not @user.in_group?(@group)
  end

  test "fail backwards dates" do
    licence = @user.join_group(@group)

    assert @user.in_group?(@group)

    assert_not licence.update(started_at: 100.days.from_now, expired_at: 100.days.ago)
    assert licence.reload.active?
    assert @user.in_group?(@group)
  end

  test "no duplicate" do
    licence1 = @user.join_group(@group)

    assert @user.in_group?(@group)

    licence2 = @user.join_group(@group)
    assert licence2.blank?

    assert licence1.revoke
    assert_not @user.in_group?(@group)

    licence2 = @user.join_group(@group)
    assert @user.in_group?(@group)
    assert licence2.present?

    assert_not licence1.restore
    assert @user.in_group?(@group)
  end
end
