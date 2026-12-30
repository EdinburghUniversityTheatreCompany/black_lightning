require "test_helper"

module Admin
  module Reimbursements
  class PaymentDetailsControllerTest < ActionController::TestCase
    include ReimbursementsTestHelpers

    setup do
      @user = users(:member)
      grant_producer_permission(@user)
      @person = create_reimbursements_person(email: @user.email)
      sign_in @user
    end

    test "edit prefills from the linked person" do
      get :edit
      assert_response :success
      assert_includes response.body, "Pat Producer"
    end

    test "update writes normalized details to the payment details record" do
      patch :update, params: {
        reimbursements_payment_details_form: {
          name: "Pat Producer", sort_code: "80-22-60", account_number: "1234 5678"
        }
      }

      assert_redirected_to admin_reimbursements_expenses_path
      details = @person.reload.payment_details
      assert_equal "80-22-60", details.sort_code,
                   "sort codes are stored in the conventional dashed form"
      assert_equal "12345678", details.account_number
    end

    test "changing the bank details resets Verified and records a masked audit line" do
      @person.create_payment_details!(sort_code: "08-99-99", account_number: "66374958", verified: true)

      patch :update, params: {
        reimbursements_payment_details_form: {
          name: "Pat Producer", sort_code: "20-20-20", account_number: "50502366"
        }
      }

      details = @person.reload.payment_details
      assert_not details.verified
      assert_includes details.notes, "Bank details updated: sort code ****2020, account ****2366 " \
                                     "by #{@user.name_or_email} (##{@user.id})"
      assert_not_includes details.notes, "50502366"
    end

    test "resubmitting the same bank details leaves Verified and the notes alone" do
      @person.create_payment_details!(sort_code: "08-99-99", account_number: "66374958", verified: true)

      patch :update, params: {
        reimbursements_payment_details_form: {
          name: "Pat Producer", sort_code: "089999", account_number: "6637 4958"
        }
      }

      details = @person.reload.payment_details
      assert details.verified
      assert_nil details.notes
    end

    test "update creates the people record for unmatched users" do
      other = users(:member_with_phone_number)
      grant_producer_permission(other)
      sign_in other

      assert_difference -> { ::Reimbursements::Person.count }, 1 do
        patch :update, params: {
          reimbursements_payment_details_form: {
            name: "Mem Ber", sort_code: "112233", account_number: "12345678"
          }
        }
      end

      assert_redirected_to admin_reimbursements_expenses_path
      created = ::Reimbursements::Person.find_by!(email: other.email)
      assert_equal created.id, other.reload.reimbursements_person_id
    end

    test "a payee another account holds is refused with a reason" do
      users(:user).update_column(:reimbursements_person_id, @person.id)

      patch :update, params: {
        reimbursements_payment_details_form: { name: "Mem Ber", sort_code: "112233", account_number: "12345678" }
      }

      assert_response :unprocessable_entity
      assert_select "li", text: /belongs to another account/
      assert_nil @person.reload.payment_details
    end

    test "invalid input re-renders with errors" do
      patch :update, params: {
        reimbursements_payment_details_form: { name: "", sort_code: "80", account_number: "1" }
      }

      assert_response :unprocessable_entity
      assert_nil @person.reload.payment_details
    end
  end
  end
end
