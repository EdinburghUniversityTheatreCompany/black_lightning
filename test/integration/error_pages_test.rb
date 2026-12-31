require "test_helper"

# The routing half of ErrorsController: an unrescued exception comes back as a GET of "/<status>"
# with the exception in the Rack env.
class ErrorPagesTest < ActionDispatch::IntegrationTest
  PAGE_NOT_FOUND = "isn&#39;t the page you are looking for".freeze

  test "a re-dispatched server error renders the 500 page, not the 404 page" do
    get "/500", env: { "action_dispatch.exception" => failure("something went wrong") }

    assert_response :internal_server_error
    assert_match "We have been informed.", response.body
    assert_no_match "something went wrong", response.body
    assert_match response.headers["X-Request-Id"], response.body
    assert_no_match PAGE_NOT_FOUND, response.body
  end

  test "a re-dispatched not found renders the 404 page" do
    get "/404", env: { "action_dispatch.exception" => failure("no such show", ActiveRecord::RecordNotFound) }

    assert_response :not_found
    assert_match PAGE_NOT_FOUND, response.body
  end

  test "a visitor sees what we wrote about a missing page, not the query behind it" do
    [ failure("Couldn't find Show with [WHERE `events`.`slug` = ?]", ActiveRecord::RecordNotFound, "Show"),
      failure("ActiveRecord::RecordNotFound", ActiveRecord::RecordNotFound),
      failure("There is no file attached.", ActiveRecord::RecordNotFound) ].zip([ false, false, true ]).each do |exception, shown|
      get "/404", env: { "action_dispatch.exception" => exception }

      assert_equal shown, response.body.include?(ERB::Util.html_escape(exception.message)), exception.message
      assert_equal shown, response.body.include?("Errors:")
    end

    get "/404.json", env: { "action_dispatch.exception" => failure("secret", ActiveRecord::RecordNotFound, "Show"), "HTTP_ACCEPT" => "application/json" }
    assert_no_match "secret", response.body
  end

  test "the error routes do not shadow the static pages" do
    get "/accessibility"

    assert_response :success
  end

  private

  # Raised rather than built, so that a failing assertion can print the exception's backtrace
  # instead of blowing up on a nil one.
  def failure(message, klass = StandardError, *details)
    raise klass.new(message, *details)
  rescue klass => e
    e
  end
end
