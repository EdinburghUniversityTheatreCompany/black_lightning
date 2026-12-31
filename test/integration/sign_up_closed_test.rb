require "test_helper"

class SignUpClosedTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "nobody can create an account through Devise" do
    assert_no_difference "User.count" do
      post "/users", params: { user: { email: "s1234567@example.com", password: "a long password", password_confirmation: "a long password" } }
    end
    assert_response :not_found
  end

  test "the sign-up page still says how to join, and the account page still works" do
    get "/users/sign_up"
    assert_response :success
    assert_match "You cannot sign up yourself", response.body

    sign_in FactoryBot.create(:member)
    get "/users/edit"
    follow_redirect! if response.redirect?
    assert_response :success
  end
end
