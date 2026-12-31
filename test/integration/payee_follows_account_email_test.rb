require "test_helper"

##
# An account's linked payee takes its new address, by whichever route the address changes.
class PayeeFollowsAccountEmailTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = FactoryBot.create(:member, email: "old@example.com", password: "a long password", password_confirmation: "a long password")
    @payee = link_payee(@user)
  end

  test "own profile" do
    sign_in @user
    put user_registration_path, params: { user: { email: "new@example.com", current_password: "a long password" } }

    assert_followed
  end

  test "admin edit" do
    sign_in users(:admin)
    put admin_user_path(@user), params: { user: { email: "new@example.com" } }

    assert_followed
  end

  test "profile completion" do
    @user.update_column(:profile_completed_at, nil)
    put profile_completion_path(token: @user.profile_completion_token),
        params: { consent: "1", user: { email: "new@example.com" } }

    assert_followed
  end

  test "membership import" do
    @user.update_column(:email, "unknown_abcd@bedlamtheatre.co.uk")
    sign_in users(:admin)
    key = "membership_import_#{SecureRandom.uuid}"
    row = { original_name: "Pat", email: "new@example.com", first_name: "Pat", last_name: "Producer" }
    Rails.cache.write(key, { activate_by_id: [ { row: row, index: 0, existing_user_id: @user.id } ] }.with_indifferent_access)
    post confirm_admin_membership_imports_path, params: { cache_key: key, actions: { "0" => "activate" } }

    assert_followed
  end

  test "account merge that keeps the other account's address" do
    source = FactoryBot.create(:member, email: "new@example.com")
    sign_in users(:admin)
    post absorb_admin_user_path(@user), params: { source_user_id: source.id, field_choice: { email: "source" } }

    assert_followed
  end

  private

  def link_payee(user)
    Reimbursements::Person.create!(name: "Pat", email: user.email).tap do |payee|
      user.update_column(:reimbursements_person_id, payee.id)
    end
  end

  def assert_followed
    assert_equal "new@example.com", @user.reload.email
    assert_equal "new@example.com", @payee.reload.email
  end
end
