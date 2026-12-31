require "application_system_test_case"

# The messages here are drawn by JavaScript, on the login layout too, so only a browser sees them.
class EmailChangeTest < ApplicationSystemTestCase
  PASSWORD = "a long password".freeze

  setup do
    @user = FactoryBot.create(:member, email: "old@example.com", password: PASSWORD, password_confirmation: PASSWORD)
    FactoryBot.create(:user, email: "used@example.com")
    login_as @user
  end

  test "a new address waits for its link, and the link's button puts it in force" do
    change_address_to "used@example.com"
    assert_text "taken"

    change_address_to "new@example.com"
    assert_text "open the link we sent to new@example.com"

    logout
    visit user_confirmation_path(confirmation_token: @user.reload.confirmation_token)
    find(".swal2-confirm").click # You need to log in
    fill_in "Email", with: "old@example.com"
    fill_in "Password", with: PASSWORD
    click_button "Log in"
    assert_text "new@example.com instead of old@example.com"
    click_button "Use this address"
    assert_text "Your email address is now new@example.com"
    assert_equal "new@example.com", @user.reload.email

    visit user_confirmation_path(confirmation_token: @user.confirmation_token)
    assert_text "This link is too old"
  end

  test "the old address stops a change while logged out" do
    change_address_to "new@example.com"
    assert_text "open the link we sent to new@example.com"
    logout
    visit stop_user_confirmation_path(token: @user.reload.generate_token_for(:stop_email_change))
    click_button "Stop the change"

    assert_text "The change is stopped"
    assert_nil @user.reload.unconfirmed_email
  end

  test "completing a profile says that a new address waits" do
    @user.update_column(:profile_completed_at, nil)
    visit profile_completion_path
    fill_in "Email", with: "new@example.com"
    check "consent"
    click_button "Complete Profile"

    assert_text "open the link we sent to new@example.com"
  end

  private

  def change_address_to(address)
    visit edit_user_registration_path
    fill_in "Email", with: address, match: :first
    fill_in "Current password", with: PASSWORD
    find("main form input[type=submit], main form button[type=submit]", match: :first).click
  end
end
