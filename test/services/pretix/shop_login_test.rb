require "test_helper"

class Pretix::ShopLoginTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  FakeClient = Struct.new(:customer) do
    def customer_by_email(email) = (customer if customer && customer["email"] == email)
  end

  setup { @user = FactoryBot.create(:member, email: "old@example.com") }

  test "a login stays the first address, however often the address changes" do
    assert_equal "old@example.com", @user.pretix_login

    [ "new@example.com", "newer@example.com", "old@example.com" ].each do |address|
      move @user, address
      assert_equal "old@example.com", @user.reload.pretix_login
    end
  end

  test "a change that still waits for its link does not count" do
    @user.update!(email: "new@example.com")

    assert_equal [ "old@example.com", nil ], [ @user.reload.email, @user.pretix_login_id ]
  end

  test "whoever takes a freed address gets a login of their own" do
    move @user, "new@example.com"
    imported = FactoryBot.create(:user, email: "unknown_1@bedlamtheatre.co.uk")
    move imported, "old@example.com"
    assert_match(/\Auser-/, imported.reload.pretix_login)

    move imported, "other@example.com"
    signed_up = FactoryBot.create(:user, email: "old@example.com")
    assert_match(/\Auser-/, signed_up.pretix_login)
    assert_not_equal imported.pretix_login, signed_up.pretix_login
  end

  test "a placeholder address is never a login" do
    imported = FactoryBot.create(:user, email: "unknown_1@bedlamtheatre.co.uk")
    move imported, "real@example.com"

    assert_equal "real@example.com", imported.reload.pretix_login
  end

  test "an address that has its own shop account signs in to that one" do
    move @user, "new@example.com"
    use_account "identifier" => "NEW1", "email" => "new@example.com", "external_identifier" => "New@example.com"

    assert_equal [ "New@example.com", "NEW1" ], [ @user.reload.pretix_login, @user.pretix_customer_identifier ]
  end

  test "someone else's shop account is left alone" do
    move @user, "new@example.com"
    customer = { "identifier" => "NEW1", "email" => "new@example.com", "external_identifier" => "theirs@example.com" }
    other = FactoryBot.create(:user, email: "other@example.com")

    [ { pretix_login_id: "theirs@example.com" }, { pretix_login_id: nil, email: "theirs@example.com" },
      { email: "other@example.com", pretix_customer_identifier: "NEW1" } ].each do |claim|
      other.update_columns(claim)
      use_account customer
      assert_equal "old@example.com", @user.reload.pretix_login, claim
    end
  end

  test "no shop account, or one with its own password, changes nothing" do
    move @user, "new@example.com"
    [ nil, { "identifier" => "NEW1", "email" => "new@example.com", "external_identifier" => nil } ].each do |customer|
      use_account customer
      assert_equal "old@example.com", @user.reload.pretix_login
    end
  end

  test "a change of address checks the shop once it is saved" do
    token = ENV["PRETIX_API_TOKEN"]
    ENV["PRETIX_API_TOKEN"] = "test-token"

    assert_enqueued_with(job: Pretix::CheckLoginJob, args: [ @user.id ]) { move @user, "new@example.com" }
    assert_no_enqueued_jobs(only: Pretix::CheckLoginJob) { @user.update!(first_name: "Sam") }
  ensure
    ENV["PRETIX_API_TOKEN"] = token
  end

  test "a merge carries the shop account along when the kept account has none" do
    { [] => "kept@example.com", [ "email" ] => "source@example.com" }.each do |keep, address|
      source = FactoryBot.create(:user, email: "source@example.com")
      source.update_column(:pretix_customer_identifier, "SOURCE")
      kept = FactoryBot.create(:user, email: "kept@example.com")
      assert kept.absorb(source, keep_from_source: keep)[:success]

      assert_equal [ address, "source@example.com", "SOURCE" ],
                   kept.reload.then { |user| [ user.email, user.pretix_login, user.pretix_customer_identifier ] }
      kept.destroy!
    end
  end

  test "a merge into the account that took the freed address gives the login back" do
    move @user, "new@example.com"
    taker = FactoryBot.create(:user, email: "old@example.com")
    assert taker.absorb(@user)[:success]

    assert_equal "old@example.com", taker.reload.pretix_login
  end

  test "a merge leaves a kept account's own shop account alone" do
    @user.update_column(:pretix_customer_identifier, "OWN")
    source = FactoryBot.create(:user, email: "source@example.com")
    source.update_column(:pretix_customer_identifier, "SOURCE")
    assert @user.absorb(source)[:success]

    assert_equal [ "old@example.com", "OWN" ], [ @user.reload.pretix_login, @user.pretix_customer_identifier ]
  end

  private

  def move(user, address)
    user.skip_reconfirmation!
    user.update!(email: address)
  end

  def use_account(customer) = Pretix::ShopLogin.new(client: FakeClient.new(customer)).use_account_holding_email(@user)
end
