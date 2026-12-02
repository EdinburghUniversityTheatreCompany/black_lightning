require "test_helper"

class Admin::GroupsControllerTest < ActionController::TestCase
  include ERB::Util
  include AcademicYearHelper

  setup do
    @admin = users(:admin)
    sign_in @admin

    @group = groups(:member)
  end

  test "should get index" do
    get :index

    assert_response :success
    assert_not_nil assigns(:groups)

    assert_equal "Groups", assigns(:title)
  end

  test "should get members group as admin" do
    members = []
    (0..2).each do
      members << FactoryBot.create(:member)
    end

    user = FactoryBot.create(:user)
    get :show, params: { id: @group }
    assert_response :success

    members.each do |member|
      assert_match html_escape(member.name_or_email), response.body
    end

    assert_no_match html_escape(user.name_or_email), response.body

    assert_match "Please add members from the membership activation page", response.body
  end

  test "should get members group as committee" do
    sign_out @admin
    sign_in FactoryBot.create(:committee)

    get :show, params: { id: @group }
    assert_response :success

    assert_no_match "You are not allowed to add members", response.body, "Committee members can see a message about adding users to groups when they do not have permission to do so."
  end

  test "should get committee group" do
    @group = Group.find_by(name: "committee")

    get :show, params: { id: @group }
    assert_response :success

    assert_match "Add User to Group", response.body
  end

  test "member can view trained group show page" do
    sign_out @admin
    sign_in users(:member)

    trained_group = groups(:dm_trained)
    get :show, params: { id: trained_group }
    assert_response :success
  end

  test "member cannot view non-trained group show page" do
    sign_out @admin
    sign_in users(:member)

    get :show, params: { id: groups(:committee) }
    assert_response :forbidden
  end

  test "member can view index and only sees trained groups" do
    sign_out @admin
    sign_in users(:member)

    get :index
    assert_response :success

    assigns(:groups).each do |group|
      assert group.trained_group?, "Non-trained group '#{group.name}' should not be visible to members on the index"
    end
  end

  test "should get new" do
    get :new
    assert_response :success
  end

  test "should create group" do
    assert_difference("Group.count") do
      post :create, params: { group: { name: "Hexagon" } }
    end

    assert Group.where(name: "Hexagon").one?

    assert_redirected_to admin_group_path(assigns(:group))
  end

  test "should not create invalid group" do
    assert_no_difference("Group.count") do
      post :create, params: { group: { name: nil } }
    end

    assert_response :unprocessable_entity
  end

  test "should get edit for hardcoded group" do
    get :edit, params: { id: groups(:admin) }
    assert_response :success

    # The group is admin, which is hardcoded.
    assert_match "You cannot change the name of this group", response.body
  end

  test "should update group" do
    group = FactoryBot.create(:group)

    put :update, params: { id: group, group: { name: "Viking" } }

    assert "Viking", assigns(:group).name
    assert_redirected_to admin_group_path(group)
  end

  test "should not update hardcoded group" do
    put :update, params: { id: groups(:admin), group: { name: "Viking" } }

    assert_response :unprocessable_entity

    assert_equal "Member", Group.find(@group.id).name
  end

  test "should not update invalid group" do
    put :update, params: { id: @group, group: { name: nil } }

    assert_response :unprocessable_entity
  end

  test "should destroy group" do
    # Create a test group that can be destroyed (not hardcoded or non-purgeable)
    test_group = FactoryBot.create(:group, name: "Test Destroyable group")

    assert_difference("Group.count", -1) do
      delete :destroy, params: { id: test_group }
    end

    assert_redirected_to admin_groups_path
  end

  test "purge_revoke should remove all users but keep the group" do
    group = groups(:committee)

    user = FactoryBot.create(:user)

    user.join_group(group)

    assert User.in_group(group).any?

    delete :purge_revoke, params: { id: group }

    assert_empty User.in_group(group)
    assert group.persisted?

    assert_redirected_to admin_group_url(group)

    assert_match "All licences have been revoked for the group", flash[:success].first
  end

  test "cannot purge_revoke members" do
    assert User.in_group(@group).any?

    delete :purge_revoke, params: { id: @group }

    assert User.in_group(@group).any?

    assert_redirected_to admin_group_url(@group)
    assert_match "Something went wrong revoking all licences for the group", flash[:error].first
  end

  test "archive" do
    user = FactoryBot.create(:user)

    user.join_group(@group.name)

    assert @group.users.any?

    put :archive, params: { id: @group }

    assert_empty @group.users, "There are still users attached to the old group."
    assert @group.persisted?

    new_group = Group.find_by(name: "#{@group.name} #{academic_year_shorthand}")
    assert new_group.present?
    assert_includes new_group.users, user, "The user did not get moved to the new group."

    assert_redirected_to admin_group_url(@group)

    assert_match "Archived the group", flash[:success].first
  end

  test "should not destroy hardcoded group" do
    hardcoded_group = groups(:admin)

    assert_no_difference("Group.count") do
      delete :destroy, params: { id: hardcoded_group }
    end

    assert_includes flash[:error], "Cannot delete hardcoded group 'Admin' as it is referenced in code"
    assert_redirected_to admin_group_path(hardcoded_group)
    assert Group.exists?(hardcoded_group.id), "Hardcoded group should still exist"
  end

  test "should not destroy non-purgeable group" do
    member_group = groups(:member)

    assert_no_difference("Group.count") do
      delete :destroy, params: { id: member_group }
    end

    assert_includes flash[:error], "Cannot delete hardcoded group 'Member' as it is referenced in code"
    assert_redirected_to admin_group_path(member_group)
    assert Group.exists?(member_group.id), "Non-purgeable group should still exist"
  end

  test "should destroy regular group" do
    regular_group = FactoryBot.create(:group, name: "Test group")

    assert_difference("Group.count", -1) do
      delete :destroy, params: { id: regular_group }
    end

    assert_includes flash[:success], "The group 'Test group' was successfully deleted."
    assert_redirected_to admin_groups_path
    assert_not Group.exists?(regular_group.id), "Regular group should be removed"
  end

  test "should not destroy committee group" do
    committee_group = groups(:committee)

    assert_no_difference("Group.count") do
      delete :destroy, params: { id: committee_group }
    end

    assert_includes flash[:error], "Cannot delete hardcoded group 'Committee' as it is referenced in code"
    assert_redirected_to admin_group_path(committee_group)
    assert Group.exists?(committee_group.id), "Committee group should still exist"
  end
end
