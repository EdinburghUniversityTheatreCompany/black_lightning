require "test_helper"

class ConstraintErrorsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup { sign_in users(:admin) }

  test "a twin saved between the uniqueness check and the insert" do
    saved = false
    race = lambda do |*, payload|
      next if saved || !payload[:sql].match?(/\ASELECT 1 AS one FROM `event_tags`/)

      saved = true
      EventTag.insert({ name: "Panto", description: "Oh yes it is" })
    end

    ActiveSupport::Notifications.subscribed(race, "sql.active_record") do
      post admin_event_tags_path, params: { event_tag: { name: "Panto", description: "Oh yes it is" } }
    end

    assert saved, "the twin was never inserted"
    assert_response :unprocessable_entity
    assert_match "saved a moment ago", response.body
  end

  test "an account deleted while the form naming it was open" do
    report = FactoryBot.create(:fault_report)
    gone = FactoryBot.create(:user).tap(&:destroy!)

    patch admin_fault_report_path(report), params: { fault_report: { fixed_by_id: gone.id } }

    assert_response :unprocessable_entity
    assert_match "has been deleted since you opened it", response.body
  end

  test "cancelling an account that must be kept says so and stays signed in" do
    author = FactoryBot.create(:news, author: FactoryBot.create(:user)).author
    sign_in author

    delete user_registration_path

    assert_redirected_to edit_user_registration_path
    assert User.exists?(author.id)
    assert_match "was not cancelled", flash[:alert]
    get edit_user_registration_path
    assert_response :success
  end

  test "cancelling an account nothing depends on deletes it" do
    user = FactoryBot.create(:user)
    sign_in user

    delete user_registration_path

    assert_not User.exists?(user.id)
    assert_match "successfully cancelled", flash[:notice]
  end

  test "an opportunity whose creator's account is gone can still be edited" do
    # Older rows hold "" for the submitter, newer ones NULL.
    [ nil, "" ].each do |stored|
      creator = FactoryBot.create(:user)
      opportunity = FactoryBot.create(:opportunity, creator: creator)
      Opportunity.where(id: opportunity.id).update_all([ "submitter_name = ?, submitter_email = ?", stored, stored ])
      creator.destroy!

      patch admin_opportunity_path(opportunity), params: {
        opportunity: { location: "Bristo Place", creator_id: "", submitter_name: "", submitter_email: "" }
      }

      assert_redirected_to admin_opportunity_path(opportunity), "stored as #{stored.inspect}"
      assert_equal "Bristo Place", opportunity.reload.location
    end
  end

  test "a fault report whose reporter's account is gone can still change status" do
    reporter = FactoryBot.create(:user)
    report = FactoryBot.create(:fault_report, reported_by: reporter, status: :reported)
    reporter.destroy!

    patch admin_fault_report_path(report), params: { fault_report: { status: "completed", reported_by_id: "" } }

    assert_redirected_to admin_fault_report_path(report)
    assert_predicate report.reload, :completed?
  end

  test "a fault report keeps a reporter" do
    post admin_fault_reports_path, params: { fault_report: { item: "Kettle", description: "Leaks" } }
    report = FaultReport.find_by!(item: "Kettle")
    assert_equal users(:admin), report.reported_by

    patch admin_fault_report_path(report), params: { fault_report: { reported_by_id: "" } }

    assert_response :unprocessable_entity
    assert_equal users(:admin), report.reload.reported_by
  end

  test "two answers in one form cannot bring attachments of the same name" do
    questionnaire = FactoryBot.create(:questionnaire)
    questions = FactoryBot.create_list(:question, 2, questionable: questionnaire)
    answers = questions.zip([ "Résumé", "resume" ]).map do |question, name|
      file = fixture_file_upload("reimbursements_receipt.pdf", "application/pdf")
      { question_id: question.id, answer: "Attached", attachments_attributes: { "0" => { name: name, access_level: 1, file: file } } }
    end

    assert_no_difference "Attachment.count" do
      put answer_admin_questionnaires_questionnaire_path(questionnaire),
          params: { admin_questionnaires_questionnaire: { answers_attributes: { "0" => answers[0], "1" => answers[1] } } }
    end

    assert_response :unprocessable_entity
    assert_select "li", text: /More than one attachment is called/
  end

  test "the public opportunity form prints an error that belongs to no field" do
    post get_involved_opportunities_path, params: {
      opportunity: { title: "", description: "Come and act", expiry_date: 2.weeks.from_now.to_date }
    }

    assert_response :unprocessable_entity
    assert_select "li", text: "must have a title, or a company and project"
  end
end
