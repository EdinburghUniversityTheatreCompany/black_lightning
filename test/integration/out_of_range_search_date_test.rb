require "test_helper"

# A date input accepts a five-digit year, which MySQL refuses as a DATE: the search used to 500.
class OutOfRangeSearchDateTest < ActionDispatch::IntegrationTest
  test "a five-digit year in a search date is ignored, not a 500" do
    get "/archives/shows", params: { q: { author_cont: "Chekhov", end_date_gteq: "11988-10-01", start_date_lteq: "" } }

    assert_response :success
  end

  # The second value is a payload from the 2026-12-30 scan.
  test "a five-digit year is ignored however the date is written" do
    [ "01/01/19670", "01/01/19670'XOR(if(now()=sysdate(),sleep(15),0))XOR'Z", "1 January 19670", "-19670-01-01" ].each do |date|
      get "/archives/shows", params: { q: { start_date_lteq: date } }
      assert_response :success, "/archives/shows with #{date}"

      get "/news", params: { q: { publish_date_gteq: date } }
      assert_response :success, "/news with #{date}"
    end
  end

  test "an out-of-range date is ignored in a list or a nested condition" do
    nested = { "0" => { a: { "0" => { name: "start_date" } }, p: "lteq", v: { "0" => { value: "19670-01-01" } } } }

    [ { start_date_in: [ "19670-01-01" ] }, { start_date_lteq_any: [ "19670-01-01" ] }, { c: nested },
      { g: { "0" => { start_date_lteq: "19670-01-01" } } } ].each do |q|
      get "/archives/shows", params: { q: q }
      assert_response :success, q.inspect
    end

    get "/news", params: { q: { publish_date_gteq: "9999-12-31 23:59:59 -0500" } }
    assert_response :success
  end

  test "text that reads as an out-of-range date still searches a name" do
    show = FactoryBot.create(:show, is_public: true, name: "Another Show")

    get "/archives/shows", params: { q: { name_cont: "1 Jan 12000" } }
    assert_select "a[href=?]", "/shows/#{show.slug}", count: 0
  end

  test "a search date in range still filters" do
    show = FactoryBot.create(:show, is_public: true, start_date: Date.new(2015, 3, 1), end_date: Date.new(2015, 3, 5))

    get "/archives/shows", params: { q: { name_cont: show.name, start_date_lteq: "2015-03-02" } }
    assert_select "a[href=?]", "/shows/#{show.slug}"

    get "/archives/shows", params: { q: { name_cont: show.name, start_date_lteq: "01/02/2015" } }
    assert_select "a[href=?]", "/shows/#{show.slug}", count: 0
  end

  test "date inputs refuse a year past 9999 in the browser" do
    get "/archives/shows"

    assert_select "input[type=date][name='q[end_date_gteq]'][max='9999-12-31']"
    assert_select "input[type=date][name='q[start_date_lteq]'][max='9999-12-31']"
  end
end
