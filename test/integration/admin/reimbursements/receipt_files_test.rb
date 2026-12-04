require "test_helper"

module Admin
  module Reimbursements
    ##
    # Receipts are served by the app, so the permission gating a claim gates its
    # receipt too. Integration rather than functional: the streaming is real
    # middleware work.
    class ReceiptFilesTest < ActionDispatch::IntegrationTest
      include ReimbursementsTestHelpers
      include Devise::Test::IntegrationHelpers

      RECEIPT_BYTES = "%PDF-1.4 42 Acacia Avenue, Edinburgh".freeze

      setup do
        backend = -> { Permission.create(action: "access", subject_class: "backend") }
        producer = Group.create!(name: "Producer")
        producer.permissions << Permission.create(action: "access", subject_class: "reimbursements")
        producer.permissions << backend.call
        finance = Group.create!(name: "Reimbursements Finance")
        finance.permissions << Permission.create(action: "manage", subject_class: "reimbursements_finance")
        finance.permissions << backend.call
        backend_only = Group.create!(name: "Backend Only")
        backend_only.permissions << backend.call

        @submitter = users(:member)
        @submitter.join_group("Producer")
        @submitter_person = create_reimbursements_person(email: @submitter.email, name: "Pat Producer")

        @stranger = FactoryBot.create(:user, email: "stranger@example.com")
        @stranger.join_group("Producer")
        create_reimbursements_person(email: @stranger.email, name: "Sam Stranger")

        @owner = FactoryBot.create(:user, email: "owner@example.com")
        @owner.join_group("Producer")
        @owner_person = create_reimbursements_person(email: @owner.email, name: "Olive Owner")

        @finance_user = FactoryBot.create(:user, email: "finance@example.com")
        @finance_user.join_group("Reimbursements Finance")

        @backend_only_user = FactoryBot.create(:user, email: "backend-only@example.com")
        @backend_only_user.join_group("Backend Only")

        @budget = create_reimbursements_budget(owners: [ @owner_person ])
        @expense = create_reimbursements_expense(person: @submitter_person, budget: @budget, receipt: false)
        attach_test_receipt(@expense, filename: "receipt.pdf", bytes: RECEIPT_BYTES)
        @receipt = @expense.receipts.first
      end

      def download_path = @receipt.download_url
      def inline_path = @receipt.url

      test "a receipt is not served to anyone who is not signed in" do
        get inline_path

        assert_redirected_to new_user_session_path
        assert_not response.body.include?("Acacia Avenue")
      end

      # Owners must check the receipt to endorse the claim.
      { "the submitter" => :@submitter, "the finance team" => :@finance_user,
        "a budget owner of the claim's budget" => :@owner }.each do |who, user|
        test "#{who} can read the receipt" do
          sign_in instance_variable_get(user)

          get inline_path

          assert_response :success
          assert_equal RECEIPT_BYTES, response.body
        end
      end

      test "a budget owner cannot read a receipt charged to someone else's budget" do
        other_expense = create_reimbursements_expense(
          person: @submitter_person, budget: create_reimbursements_budget(name: "Not theirs"), receipt: false
        )
        attach_test_receipt(other_expense, filename: "other.pdf", bytes: RECEIPT_BYTES)
        sign_in @owner

        get other_expense.receipts.first.url

        assert_response :not_found
      end

      # 404 rather than 403, so a probe doesn't learn which claims exist.
      { "another producer" => :@stranger, "a user with backend access alone" => :@backend_only_user }.each do |who, user|
        test "#{who} gets a 404, not the receipt" do
          sign_in instance_variable_get(user)

          get inline_path

          assert_response :not_found
          assert_not response.body.include?("Acacia Avenue")
        end
      end

      test "a receipt id is not honoured against a different claim" do
        mine = create_reimbursements_expense(person: @submitter_person, budget: @budget, receipt: false)
        attach_test_receipt(mine, filename: "mine.pdf", bytes: "%PDF-1.4 mine")
        sign_in @submitter

        get inline_admin_reimbursements_expense_receipt_path(mine.record_id, @receipt.attachment_id)

        assert_response :not_found
      end

      test "the download URL sends the file as an attachment, the inline one for viewing" do
        sign_in @submitter

        get download_path
        assert_response :success
        assert_match(/^attachment/, response.headers["Content-Disposition"])
        assert_match "receipt.pdf", response.headers["Content-Disposition"]

        get inline_path
        assert_match(/^inline/, response.headers["Content-Disposition"])
        assert_equal "application/pdf", response.media_type
      end

      test "a served receipt is never marked publicly cacheable" do
        sign_in @submitter

        get inline_path

        assert_no_match(/public/, response.headers["Cache-Control"].to_s)
        assert_match(/private/, response.headers["Cache-Control"].to_s)
      end

      test "byte-range requests are honoured for the in-page PDF viewer" do
        sign_in @submitter

        get inline_path, headers: { "Range" => "bytes=0-7" }

        assert_response :partial_content
        assert_equal "%PDF-1.4", response.body
      end

      test "an image receipt gets a thumbnail, served through the same gate" do
        expense = create_reimbursements_expense(person: @submitter_person, budget: @budget, receipt: false)
        expense.receipt_files.attach(
          io: StringIO.new(File.binread(Rails.root.join("test/fixtures/files/renderable_receipt.png"))),
          filename: "receipt.png", content_type: "image/png"
        )
        thumbnail_path = expense.reload.receipts.first.thumbnail_url
        assert thumbnail_path.present?, "an image receipt should offer a thumbnail"

        get thumbnail_path
        assert_redirected_to new_user_session_path, "the thumbnail must be gated too"

        sign_in @submitter
        get thumbnail_path
        assert_response :success
      end

      test "a receipt that cannot be rendered gets a 404, so the viewer shows its icon" do
        sign_in @submitter

        get thumbnail_admin_reimbursements_expense_receipt_path(@expense.record_id, @receipt.attachment_id)

        assert_response :not_found
      end

      # Production: Wasabi cut a stored thumbnail's body short. ActiveStorage answers that
      # itself, so the render-failure fallback must not answer a second time (DoubleRenderError).
      test "a thumbnail that cannot be read from storage answers once, with the storage error" do
        expense = create_reimbursements_expense(person: @submitter_person, budget: @budget, receipt: false)
        expense.receipt_files.attach(
          io: StringIO.new(File.binread(Rails.root.join("test/fixtures/files/renderable_receipt.png"))),
          filename: "receipt.png", content_type: "image/png"
        )
        thumbnail_path = expense.reload.receipts.first.thumbnail_url
        sign_in @submitter
        get thumbnail_path
        assert_response :success

        # A directory where the stored file should be: the read fails as a broken download does.
        variant_path = ActiveStorage::Blob.service.path_for(ActiveStorage::VariantRecord.last.image.blob.key)
        FileUtils.rm(variant_path)
        FileUtils.mkdir(variant_path)

        # The exception the action ended with is what production reports to Honeybadger.
        payloads = []
        ActiveSupport::Notifications.subscribed(->(*, payload) { payloads << payload }, "process_action.action_controller") do
          get thumbnail_path
        end

        assert_response :internal_server_error
        assert_equal "Errno::EISDIR", payloads.last[:exception]&.first
      end
    end
  end
end
