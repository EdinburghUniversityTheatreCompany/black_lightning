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
end
