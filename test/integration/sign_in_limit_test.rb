require "test_helper"

class SignInLimitTest < ActionDispatch::IntegrationTest
  PASSWORD = "123Hel#2".freeze

  setup do
    Rails.cache.clear
    @user = FactoryBot.create(:user, email: "s1234567@ed.ac.uk", password: PASSWORD)
  end

  teardown { Rails.cache.clear }

  test "after ten attempts even the right password is refused, until the time is up" do
    10.times { attempt }
    assert_response :unprocessable_entity

    # Other spellings of the same address count too.
    [ @user.email, " S1234567@SMS.ed.ac.uk ", "\u015B1234567@ed.ac.uk", "s1234567@\u00E9d.ac.uk" ].each do |email|
      attempt email:, password: PASSWORD
      assert_response :too_many_requests
      assert_match "Too many attempts to log in", response.body
      assert_match new_user_password_path, response.body
    end
    get edit_user_registration_path
    assert_redirected_to new_user_session_path

    travel 16.minutes
    attempt password: PASSWORD
    assert_response :redirect
    get edit_user_registration_path
    assert_not_equal new_user_session_url, response.location
  end

  test "guesses from one place do not lock the owner out, until they come from many" do
    11.times { attempt from: "203.0.113.9" }
    assert_response :too_many_requests
    attempt from: "198.51.100.1"
    assert_response :unprocessable_entity

    39.times { |i| attempt from: "192.0.2.#{i}" }
    attempt password: PASSWORD, from: "198.51.100.7"
    assert_response :too_many_requests
  end

  test "one place cannot try a password on account after account" do
    100.times { |i| attempt email: "member#{i}@example.com" }
    assert_response :unprocessable_entity

    attempt email: "another@example.com"
    assert_response :too_many_requests
  end

  test "one IPv6 network is one place, and a faked address is not an error" do
    10.times { |i| attempt from: "2001:db8:1:2::#{i}" }
    attempt from: "2001:db8:1:2:ffff::1"
    assert_response :too_many_requests

    attempt from: "nonsense"
    assert_response :unprocessable_entity
  end

  test "a refused JSON attempt answers 429 too" do
    11.times { post user_session_path(format: :json), params: { user: { email: "nobody@example.com", password: "x" } } }
    assert_response :too_many_requests
  end

  test "malformed params count as an attempt instead of failing" do
    11.times { post user_session_path, params: { user: { email: [ "a" ], password: { b: "c" } } } }
    assert_response :too_many_requests
  end

  private

  def attempt(email: @user.email, password: "wrong", from: "203.0.113.9")
    post user_session_path, params: { user: { email:, password: } }, headers: { "CF-Connecting-IP" => from }
  end
end
