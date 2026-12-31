require "test_helper"

class UserPayeeEmailTest < ActiveSupport::TestCase
  include ReimbursementsTestHelpers
  include HoneybadgerTestHelpers

  setup do
    @user = FactoryBot.create(:user, email: "old@example.com")
    @payee = create_reimbursements_person(email: "old@example.com")
    @user.update!(reimbursements_person: @payee)
  end

  test "a payee that only matches on the address stays put" do
    unlinked = create_reimbursements_person(email: "match@example.com")
    move(FactoryBot.create(:user, email: "match@example.com"), "elsewhere@example.com")

    assert_equal "match@example.com", unlinked.reload.email
  end

  test "an address set apart from the account's survives every other edit" do
    @payee.update!(email: "chosen@example.com")
    @user.reload.update!(first_name: "Renamed")

    assert_equal "chosen@example.com", @payee.reload.email
  end

  test "an address another payee holds is left alone and reported without addresses" do
    other = create_reimbursements_person(name: "Other", email: "taken@example.com")

    notices = capture_honeybadger_notices { move(@user, "Taken@example.com") }

    assert_equal "taken@example.com", @user.reload.email
    assert_equal "old@example.com", @payee.reload.email
    assert_equal "taken@example.com", other.reload.email
    error, options = notices.sole
    assert_kind_of User::PayeeEmailNotMoved, error
    assert_equal({ user_id: @user.id, payee_id: @payee.id }, options[:context])
    assert_no_match(/@/, error.message)
    assert_predicate @payee, :account_email_differs?
  end

  test "a refused account change moves no payee" do
    FactoryBot.create(:user, email: "used@example.com")

    assert_not @user.update(email: "used@example.com")
    create_reimbursements_person(name: "Other", email: "taken@example.com")
    notices = capture_honeybadger_notices do
      %w[new@example.com taken@example.com].each do |address|
        User.transaction do
          move(@user.reload, address)
          raise ActiveRecord::Rollback
        end
      end
    end

    assert_empty notices
    assert_equal "old@example.com", @payee.reload.email
  end

  test "a payee imported without a name still follows" do
    @payee.update_column(:name, "")
    move(@user, "new@example.com")

    assert_equal "new@example.com", @payee.reload.email
  end

  test "a payee never takes a placeholder address" do
    %w[temp_ab12@bedlamtheatre.co.uk unknown_ab12@bedlamtheatre.co.uk].each do |placeholder|
      move(@user, placeholder)

      assert_equal "old@example.com", @payee.reload.email
      assert_not @payee.account_email_differs?
    end
  end

  private

  def move(user, address)
    user.skip_reconfirmation! # as if confirmed
    user.update!(email: address)
  end
end
