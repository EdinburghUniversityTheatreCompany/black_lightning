require "test_helper"

class Admin::GroupLicencesControllerTest < ActionController::TestCase
  include ERB::Util
  include AcademicYearHelper

  setup do
    @admin = users(:admin)
    sign_in @admin

    @group = groups(:member)
  end

  test "should create as admin" do
    user = FactoryBot.create(:user, first_name: "Finbar", last_name: "the Viking")

    post :create, params: { group_licence: { group_id: @group.id, user_id: user.id } }

    assert user.member?

    assert_equal [ "Finbar the Viking has been added to the group of Member" ], flash[:success]
    assert_redirected_to admin_group_licences_url()
  end

  test "should not create for user already has the group" do
    user = FactoryBot.create(:member, first_name: "Dennis", last_name: "the Donkey")

    post :create, params: { group_licence: { group_id: @group.id, user_id: user.id } }

    assert user.member?

    assert_equal [ "Dennis the Donkey already has a licence for the Member group" ], flash[:success]
    assert_redirected_to admin_group_licences_url()
  end

  test "should not create for user that does not exist" do
    post :create, params: { group_licence: { group_id: @group.id, user_id: -1 } }

    assert_not @group.licences.pluck(:user_id).any? { |id| id == -1 }
    assert_redirected_to admin_group_licences_url()
  end

  test "should not create as regular user" do
    sign_out @admin

    signed_in_user = users(:member)
    sign_in signed_in_user

    assert signed_in_user.cannot?(:create, GroupLicence, group: { id: @group.id }), "The user should not have permission to creates to the group."

    user = FactoryBot.create(:user, first_name: "Finbar", last_name: "the Viking")

    post :create, params: { group_licence: { group_id: @group.id, user_id: user.id } }

    assert_not user.member?, "The user was added to the group even though non-admins should not be able to do so."
  end

  test "should revoke as admin" do
    user = FactoryBot.create(:user, first_name: "Finbar", last_name: "the Viking")
    licence = user.join_group(@group)

    assert user.in_group?(@group)

    put :revoke, params: { id: licence }

    assert_not user.reload.in_group?(@group)
    assert_equal [ "Revoked the Member licence from Finbar the Viking" ], flash[:success]
    assert_redirected_to admin_group_licences_url()
  end

  test "should restore as admin" do
    user = FactoryBot.create(:user, first_name: "Finbar", last_name: "the Viking")
    licence = user.join_group(@group)

    licence.revoke

    assert_not user.in_group?(@group)

    put :restore, params: { id: licence }

    assert user.reload.in_group?(@group)
    assert_equal [ "Restored the Member licence to Finbar the Viking" ], flash[:success]
    assert_redirected_to admin_group_licences_url()
  end

  test "should revoke if has parent group" do
    sign_out @admin

    # Create a user with manage_trained_groups permission
    user_with_permission = users(:committee)
    sign_in user_with_permission

    assert user_with_permission.can?(:revoke, GroupLicence, group: { id: @group.id }), "User should be able to remove users from the trained group"

    # Create a trained group and add a user to it
    trained_group = FactoryBot.create(:group, name: "Test Trained")
    trained_group.parents << groups(:committee)
    user_to_remove = FactoryBot.create(:user, first_name: "Test", last_name: "User")
    licence = user_to_remove.join_group(trained_group.name)

    assert user_to_remove.in_group?(trained_group.name)

    put :revoke, params: { id: licence }

    assert_not user_to_remove.reload.in_group?(trained_group.name)
    assert_equal [ "Revoked the Test Trained licence from Test User" ], flash[:success]
    assert_redirected_to admin_group_licences_url()
  end

  test "should restore if has parent group" do
    sign_out @admin

    # Create a user with manage_trained_groups permission
    user_with_permission = users(:committee)
    sign_in user_with_permission

    assert user_with_permission.can?(:restore, GroupLicence, group: { id: @group.id }), "User should be able to restore users to the trained group"

    # Create a trained group and add a user to it
    trained_group = FactoryBot.create(:group, name: "Test Trained")
    trained_group.parents << groups(:committee)
    user_to_remove = FactoryBot.create(:user, first_name: "Test", last_name: "User")
    licence = user_to_remove.join_group(trained_group.name)

    licence.revoke

    assert_not user_to_remove.in_group?(trained_group.name)

    put :restore, params: { id: licence }

    assert user_to_remove.reload.in_group?(trained_group.name)
    assert_equal [ "Restored the Test Trained licence to Test User" ], flash[:success]
    assert_redirected_to admin_group_licences_url()
  end

  test "should not revoke arbitrary group without admin permission" do
    sign_out @admin

    # Create a user with manage_trained_groups permission
    user_with_permission = FactoryBot.create(:user)
    group = FactoryBot.create(:group, name: "Test Manager")
    user_with_permission.join_group(group.name)
    sign_in user_with_permission

    # Try to remove from a non-trained group
    user_to_remove = FactoryBot.create(:user, first_name: "Test", last_name: "User")
    licence = user_to_remove.join_group(@group.name)

    assert user_to_remove.in_group?(@group.name)

    put :revoke, params: { id: licence }

    assert user_to_remove.reload.in_group?(@group.name)
    assert_response 403
  end

  test "should not restore arbitrary group without admin permission" do
    sign_out @admin

    # Create a user with manage_trained_groups permission
    user_with_permission = FactoryBot.create(:user)
    group = FactoryBot.create(:group, name: "Test Manager")
    user_with_permission.join_group(group.name)
    sign_in user_with_permission

    # Try to remove from a non-trained group
    user_to_remove = FactoryBot.create(:user, first_name: "Test", last_name: "User")
    licence = user_to_remove.join_group(@group.name)

    licence.revoke

    assert_not user_to_remove.in_group?(@group.name)

    put :restore, params: { id: licence }

    assert_not user_to_remove.reload.in_group?(@group.name)
    assert_response 403
  end

  test "should create if has parent group" do
    sign_out @admin

    # Create a user with manage_trained_groups permission
    user_with_permission = users(:committee)

    sign_in user_with_permission

    assert user_with_permission.can?(:create, GroupLicence), "User should be able to creates to trained group"

    # Create a trained group and try to add a user to it
    trained_group = FactoryBot.create(:group, name: "Test Trained")
    trained_group.parents << groups(:committee)
    user_to_add = FactoryBot.create(:user, first_name: "Test", last_name: "User")

    assert_not user_to_add.in_group?(trained_group.name)

    post :create, params: { group_licence: { group_id: trained_group.id, user_id: user_to_add.id } }

    assert user_to_add.reload.in_group?(trained_group.name), "group should have the user added to it."
    assert_equal [ "Test User has been added to the group of Test Trained" ], flash[:success]
    assert_redirected_to admin_group_licences_url()
  end

  test "should not revoke expired as admin" do
    user = FactoryBot.create(:user, first_name: "Finbar", last_name: "the Viking")
    licence = user.join_group(@group)

    licence.force_expire

    assert licence.expired?
    assert_not user.reload.in_group?(@group)

    put :revoke, params: { id: licence }

    assert_not user.reload.in_group?(@group)
  end

  test "should not restore expired as admin" do
    user = FactoryBot.create(:user, first_name: "Finbar", last_name: "the Viking")
    licence = user.join_group(@group)

    licence.force_expire

    assert licence.expired?
    assert_not user.reload.in_group?(@group)

    put :restore, params: { id: licence }

    assert_not user.reload.in_group?(@group)
  end

  test "should redirect to referrer" do
    user = FactoryBot.create(:user, first_name: "Finbar", last_name: "the Viking")
    licence = user.join_group(@group)

    @request.headers[:HTTP_REFERER] = admin_group_url(@group)
    put :revoke, params: { id: licence }

    assert_redirected_to admin_group_url(@group)
  end
end
