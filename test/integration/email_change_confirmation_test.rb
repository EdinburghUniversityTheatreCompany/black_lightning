require "test_helper"

##
# A person's own email change waits until they confirm it through the link sent to the new address.
class EmailChangeConfirmationTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include HoneybadgerTestHelpers

  PASSWORD = "a long password".freeze
  NEW_PASSWORD = { password: "another password", password_confirmation: "another password" }.freeze

  class RefusingDelivery
    def initialize(*) = nil
    def deliver!(*) = raise(Net::SMTPFatalError, "550 no such user")
  end

  setup do
    @user = FactoryBot.create(:member, email: "old@example.com", student_id: nil,
                                       password: PASSWORD, password_confirmation: PASSWORD)
    @payee = Reimbursements::Person.create!(name: "Pat", email: "old@example.com")
    @user.update_column(:reimbursements_person_id, @payee.id)
    ActionMailer::Base.deliveries.clear
  end

  test "own profile" do
    request_change("s1234567@ed.ac.uk")

    assert_waiting_for "s1234567@ed.ac.uk"
    assert_match(/s1234567@ed\.ac\.uk/, flash[:success].to_s)
    get edit_admin_user_path(@user)
    assert_select "main form", /Waiting.*s1234567@ed\.ac\.uk/m

    confirm

    assert_in_force "s1234567@ed.ac.uk"
    assert_equal "s1234567", @user.student_id
  end

  test "your own user page asks for the current password only to change your email or password" do
    [ @user, users(:admin) ].each do |user|
      user.update!(password: PASSWORD, password_confirmation: PASSWORD)
      sign_in user
      before = User.find(user.id).attributes.slice("email", "encrypted_password", "unconfirmed_email")

      [ { email: "new@example.com" }, NEW_PASSWORD, { email: "new@example.com", current_password: "wrong" },
        { email: "new@example.com", current_password: { x: "y" } } ].each do |change|
        put admin_user_path(user), params: { user: { first_name: "Sam", **change } }
        assert_response :unprocessable_entity
        assert_select "main form", /Current password is (needed to change your email or password|not right)/
        assert_select "main input[name='user[first_name]'][value=Sam]"
        assert_equal before, User.find(user.id).attributes.slice(*before.keys)
      end

      put admin_user_path(user), params: { user: { first_name: "Sam", email: user.email, password: "" } }
      assert_redirected_to admin_user_path(user)
      assert_equal "Sam", user.reload.first_name
    end
  end

  test "a new password typed once is refused on your own user page" do
    sign_in @user
    put admin_user_path(@user), params: { user: { current_password: PASSWORD, password: "a typing mistake", password_confirmation: "" } }

    assert_response :unprocessable_entity
    assert @user.reload.valid_password?(PASSWORD)
  end

  test "a refused save says what went wrong and what to enter again" do
    sign_in @user
    avatar = fixture_file_upload(Rails.root.join("test/test.png"), "image/png")
    put admin_user_path(@user), params: { user: { current_password: "wrong", avatar: avatar, **NEW_PASSWORD } }

    assert_select "main form", /Current password is not right/
    assert_select "main form", /Enter your new password again/
    assert_select "main form", /Choose your picture again/
    assert_not @user.reload.avatar.attached?
  end

  test "a new password on your own user page keeps you signed in" do
    sign_in @user
    put admin_user_path(@user), params: { user: { current_password: PASSWORD, **NEW_PASSWORD } }

    assert @user.reload.valid_password?(NEW_PASSWORD[:password])
    get edit_admin_user_path(@user)
    assert_response :success
  end

  test "an old sms address does not count as a change on your own user page" do
    User.where(id: @user.id).update_all("email = 's1234567@sms.ed.ac.uk'")
    sign_in User.find(@user.id)
    put admin_user_path(@user), params: { user: { first_name: "Sam", email: "s1234567@sms.ed.ac.uk" } }

    assert_redirected_to admin_user_path(@user)
  end

  test "the settings page sends you to your user page, unless you cannot open that" do
    sign_in @user
    get edit_user_registration_path
    assert_redirected_to edit_admin_user_path(@user)
    follow_redirect!
    assert_select "main form[action=?] input[value=delete]", user_registration_path

    former = FactoryBot.create(:user, email: "former@example.com", password: PASSWORD, password_confirmation: PASSWORD)
    sign_in former
    get edit_user_registration_path
    assert_response :success
    put user_registration_path, params: { user: { email: "new@example.com", current_password: PASSWORD } }
    assert_equal "new@example.com", former.reload.unconfirmed_email
    assert_match(/new@example\.com/, flash[:notice].to_s)
  end

  test "profile completion" do
    @user.update_column(:profile_completed_at, nil)
    put profile_completion_path(token: @user.profile_completion_token),
        params: { consent: "1", user: { email: "new@example.com", **NEW_PASSWORD } }

    assert_match(/new@example\.com/, flash[:success].to_s)
    assert_waiting_for "new@example.com"
    confirm
    assert_in_force "new@example.com"
  end

  test "an admin's edit of someone else applies at once and drops a waiting change" do
    request_change("typo@example.com")
    waiting_link = link
    sign_in users(:admin)
    put admin_user_path(@user), params: { user: { email: "new@example.com" } }

    assert_in_force "new@example.com"
    sign_in @user
    patch waiting_link
    assert_in_force "new@example.com"
  end

  test "opening either link changes nothing: mail scanners open links too" do
    request_change("new@example.com")
    [ link, stop_link ].each do |path|
      get path
      assert_response :success
    end

    assert_waiting_for "new@example.com"
  end

  test "the person can sign in with the old address until they confirm, then with the new one" do
    request_change("new@example.com")
    sign_out @user
    assert_signs_in "old@example.com"
    sign_in @user
    confirm
    sign_out @user
    assert_signs_in "new@example.com"
  end

  test "only the account's owner can confirm: a mistyped address reaches a stranger" do
    request_change("stranger@example.com")
    sign_out @user
    get link
    assert_redirected_to new_user_session_path
    patch link
    assert_waiting_for "stranger@example.com"

    sign_in users(:member)
    get link
    assert_response :redirect
    patch link
    assert_waiting_for "stranger@example.com"
    assert_not_equal "stranger@example.com", users(:member).reload.email
  end

  test "the old address can stop the change, logged in or not" do
    [ true, false ].each do |logged_in|
      request_change("thief@example.com")
      waiting_link = link
      sign_out @user unless logged_in
      get stop_link
      delete css_select("main form, form").find { |form| form["action"].include?("token=") }["action"]
      follow_redirect! while response.redirect?
      assert_response :success

      sign_in @user.reload
      patch waiting_link
      assert_in_force "old@example.com"
    end
  end

  # Rails signs these tokens but does not encrypt them.
  test "the stop link does not give away the confirmation token" do
    request_change("new@example.com")

    payload = Base64.urlsafe_decode64(CGI.unescape(stop_link[/token=([^&]+)/, 1]).split("--").first)
    assert_match(/stop_email_change/, payload)
    assert_not_includes payload, @user.reload.confirmation_token
  end

  test "the first warning's stop link also stops a second request" do
    request_change("thief@example.com")
    first_stop_link = stop_link
    request_change("thief@example.com")
    delete first_stop_link.sub("/stop?", "?")

    assert_in_force "old@example.com"
  end

  test "the old address is told when the change is done, and its stop link then says who to write to" do
    request_change("new@example.com")
    stop = stop_link
    confirm

    assert_match(/is now.*new@example\.com/m, mail_to("old@example.com"))
    [ stop, stop_user_confirmation_path, stop_user_confirmation_path(token: [ "x" ]) ].each do |dead|
      get dead
      assert_match(/secretary@/, flash[:alert])
    end
    delete user_confirmation_path(token: "nope")
    assert_in_force "new@example.com"
  end

  test "a new password cancels a waiting change and forgets every remembered browser" do
    { "reset" => -> { reset_password }, "Edit User" => -> { change_password } }.each do |route, set_new_password|
      request_change("thief@example.com")
      waiting_link = link
      @user.remember_me!
      cookie = User.serialize_into_cookie(@user)
      assert_equal @user, User.serialize_from_cookie(*cookie)

      set_new_password.call

      assert @user.reload.valid_password?(NEW_PASSWORD[:password]), route
      assert_nil User.serialize_from_cookie(*cookie), route
      sign_in @user
      patch waiting_link
      assert_in_force "old@example.com"
      @user.update!(password: PASSWORD, password_confirmation: PASSWORD)
    end
  end

  test "a link that is old, replaced, unknown or not a string changes nothing" do
    request_change("first@example.com")
    first = link
    request_change("second@example.com")
    second = link

    [ first, user_confirmation_path, user_confirmation_path(confirmation_token: "nope"), user_confirmation_path(confirmation_token: [ "x" ]) ].each do |dead|
      get dead
      assert_response :redirect
      patch dead
      assert_response :redirect
      assert_waiting_for "second@example.com", mails: []
    end

    travel 4.days do
      patch second
      assert_equal "old@example.com", @user.reload.email
      assert_match(/too old/, flash[:alert].to_s)
      get edit_admin_user_path(@user)
      assert_select "form", text: /Waiting/, count: 0
    end
  end

  test "an address someone else took while the change waited is refused" do
    request_change("new@example.com")
    waiting_link = link
    FactoryBot.create(:user, email: "new@example.com")

    patch waiting_link

    assert_equal "old@example.com", @user.reload.email
    assert_match(/taken\.\z/, flash[:alert].to_s)
  end

  test "asking for the same address again sends a new link" do
    request_change("new@example.com")
    first = link
    request_change("new@example.com")

    assert_not_equal first, link
    assert_match(/new@example\.com/, flash[:success].to_s)
  end

  test "an address in use is refused on the form, as before" do
    FactoryBot.create(:user, email: "used@example.com")
    request_change("used@example.com")

    assert_response :unprocessable_content
    assert_empty ActionMailer::Base.deliveries
    assert_nil @user.reload.unconfirmed_email
  end

  test "a mail that cannot be sent does not lose the change" do
    method = Devise::Mailer.delivery_method
    Devise::Mailer.add_delivery_method(:refusing, RefusingDelivery)
    Devise::Mailer.delivery_method = :refusing
    notices = capture_honeybadger_notices { request_change("new@example.com") }

    assert_redirected_to admin_user_path(@user)
    assert_waiting_for "new@example.com", mails: []
    assert_equal 2, notices.size
  ensure
    Devise::Mailer.delivery_method = method
  end

  test "an old sms address becomes its ed.ac.uk twin without a question" do
    User.where(id: @user.id).update_all("email = 's1234567@sms.ed.ac.uk'")
    sign_in User.find(@user.id)
    put user_registration_path, params: { user: { email: "s1234567@sms.ed.ac.uk", current_password: PASSWORD } }

    assert_equal "s1234567@ed.ac.uk", @user.reload.email
    assert_nil @user.unconfirmed_email
    assert_empty ActionMailer::Base.deliveries
  end

  test "an account that never confirmed anything signs in and is not mailed" do
    assert_nil @user.confirmed_at
    assert_signs_in "old@example.com"
    assert_empty ActionMailer::Base.deliveries
  end

  test "a merge replaces a waiting change" do
    request_change("new@example.com")
    source = FactoryBot.create(:member, email: "kept@example.com")

    assert @user.reload.absorb(source, keep_from_source: [ "email" ])[:success]

    assert_in_force "kept@example.com"
  end

  test "the token is kept out of the edit history" do
    request_change("new@example.com")
    @user.reload.update!(first_name: "Pat") # its version stores the state that holds the token

    assert_match(/new@example\.com/, @user.versions.last.object)
    assert_no_match(/#{@user.confirmation_token}/, @user.versions.last.object)
  end

  private

  def request_change(address)
    ActionMailer::Base.deliveries.clear
    sign_in @user.reload
    put admin_user_path(@user), params: { user: { email: address, current_password: PASSWORD } }
  end

  def change_password
    put admin_user_path(@user), params: { user: { current_password: PASSWORD, **NEW_PASSWORD } }
  end

  def reset_password
    token = @user.reload.send_reset_password_instructions
    sign_out @user
    put user_password_path, params: { user: { reset_password_token: token, **NEW_PASSWORD } }
  end

  # From the mails, as the person would.
  def link = path_in(@user.reload.unconfirmed_email, "confirmation_token=")
  def stop_link = path_in("old@example.com", "/stop?")

  def path_in(address, part)
    URI(Nokogiri::HTML(mail_to(address)).at_css("a[href*='#{part}']")["href"]).request_uri
  end

  def mail_to(address)
    mail = ActionMailer::Base.deliveries.reverse.find { |sent| sent.to == [ address ] }
    (mail.html_part || mail).body.decoded
  end

  def confirm = patch(link)

  def assert_waiting_for(address, mails: [ address, "old@example.com" ])
    assert_equal "old@example.com", @user.reload.email
    assert_equal address, @user.unconfirmed_email
    assert_nil @user.student_id
    assert_equal "old@example.com", @payee.reload.email
    assert_empty mails - ActionMailer::Base.deliveries.flat_map(&:to)
  end

  def assert_in_force(address)
    assert_equal address, @user.reload.email
    assert_nil @user.unconfirmed_email
    assert_equal address, @payee.reload.email
  end

  def assert_signs_in(address)
    post user_session_path, params: { user: { email: address, password: PASSWORD } }
    assert_equal @user, controller.current_user, address
    sign_out @user
  end
end
