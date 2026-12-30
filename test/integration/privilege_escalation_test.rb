require "test_helper"

class PrivilegeEscalationTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "someone who manages a group cannot put another group under it" do
    managers = Group.create!(name: "Kit Managers")
    kit = Group.create!(name: "Kit Users")
    managers.children << kit
    manager = FactoryBot.create(:committee)
    GroupLicence.create!(group: managers, user: manager)
    sign_in manager

    patch "/admin/groups/#{kit.id}", params: { group: {
      name: "Kit Borrowers",
      children_attributes: { "0" => { id: groups(:admin).id } }, parents_attributes: { "0" => { id: groups(:committee).id } }
    } }

    assert_equal "Kit Borrowers", kit.reload.name, "the manager may still rename it"
    assert_empty kit.children
    assert_equal [ managers ], kit.parents.to_a
  end

  test "someone who may edit users cannot edit, delete or merge an admin" do
    editor = FactoryBot.create(:committee)
    group = Group.create!(name: "User Editors")
    group.permissions << Admin::Permission.find_or_create_by!(subject_class: "User", action: "manage")
    GroupLicence.create!(group: group, user: editor)
    admin = users(:admin)
    member = users(:member)
    sign_in editor

    assert Ability.new(editor).can?(:update, member)

    patch "/admin/users/#{admin.id}", params: { user: { email: "taken@example.com" } }
    assert_response :forbidden
    delete "/admin/users/#{admin.id}"
    assert_response :forbidden
    post "/admin/users/#{member.id}/absorb", params: { source_user_id: admin.id, field_choice: { email: "source" } }
    assert_response :forbidden

    assert_not_equal "taken@example.com", admin.reload.email
    assert_predicate admin, :admin?
  end

  # Group.resolve asks MySQL, whose collation ignores case and accents.
  test "a group cannot be renamed to one the code looks up by name" do
    group = Group.create!(name: "Kit Users")

    [ "Admin", "admin", " ADMIN ", "\u00C1dmin", "Bar Trained" ].each do |name|
      assert_not group.update(name: name), "renamed to #{name.inspect}"
    end
  end

  test "someone who may manage licences cannot hand out Admin" do
    manager = FactoryBot.create(:committee)
    group = Group.create!(name: "Licence Managers")
    group.permissions << Admin::Permission.find_or_create_by!(subject_class: "GroupLicence", action: "manage")
    GroupLicence.create!(group: group, user: manager)
    sign_in User.find(manager.id)

    post "/admin/group_licences", params: { group_licence: { group_id: groups(:admin).id, user_id: manager.id } }
    assert_response :forbidden
    assert_not_predicate User.find(manager.id), :admin?

    post "/admin/group_licences", params: { group_licence: { group_id: groups(:bar_trained).id, user_id: manager.id } }
    assert User.find(manager.id).in_group?("Bar Trained"), "other groups still work"
  end

  test "someone who may manage groups cannot empty the Admin group, nor edit an admin who starts later" do
    manager = FactoryBot.create(:committee)
    group = Group.create!(name: "Group Managers")
    %w[Group User GroupLicence].each { |subject| group.permissions << Admin::Permission.find_or_create_by!(subject_class: subject, action: "manage") }
    GroupLicence.create!(group: group, user: manager)
    future_admin = FactoryBot.create(:member)
    GroupLicence.create!(group: groups(:admin), user: future_admin, started_at: 1.day.from_now)
    groups(:admin).update!(name: "admin") # recasing is allowed, and must not switch the rule off
    ability = Ability.new(User.find(manager.id))

    %i[update destroy archive purge_revoke purge_expire].each { |action| assert ability.cannot?(action, groups(:admin)), action }
    assert ability.can?(:update, groups(:bar_trained))
    assert ability.cannot?(:update, future_admin)
    assert ability.cannot?(:revoke, GroupLicence.find_by(group: groups(:admin), user: users(:admin)))
  end

  test "someone whose Admin licence starts later can still edit their own account" do
    future_admin = FactoryBot.create(:member)
    GroupLicence.create!(group: groups(:admin), user: future_admin, started_at: 1.day.from_now)

    assert Ability.new(User.find(future_admin.id)).can?(:update, future_admin)
  end

  test "a membership import cannot merge a row into a user it did not offer, nor set an admin's email" do
    importer = FactoryBot.create(:committee)
    group = Group.create!(name: "User Editors")
    group.permissions << Admin::Permission.find_or_create_by!(subject_class: "User", action: "manage")
    GroupLicence.create!(group: group, user: importer)
    sign_in importer
    admin = users(:admin)
    placeholder = "unknown_abcd@bedlamtheatre.co.uk"
    admin.update_column(:email, placeholder)
    row = { original_name: "Eve", email: "eve@example.com", first_name: "Eve", last_name: "Eve" }

    [ [], [ admin.id ] ].each do |offered|
      key = "membership_import_#{SecureRandom.uuid}"
      Rails.cache.write(key, { fuzzy: [ { row: row, index: 0, existing_user_ids: offered } ] }.with_indifferent_access)
      post confirm_admin_membership_imports_path, params: { cache_key: key, actions: { "0" => "merge_#{admin.id}" } }

      assert_response :redirect
      assert_equal placeholder, admin.reload.email
    end
  end
end
