# frozen_string_literal: true

require "test_helper"

# Role#archive is the annual de-membering and removes people with users.clear
# (delete_all), which fires NO association callbacks, so it needs the explicit enqueue
# these tests pin. See docs/pretix/membership-sync.md.
class GroupPretixSyncTest < ActiveSupport::TestCase
  setup do
    @token = ENV["PRETIX_API_TOKEN"]
    ENV["PRETIX_API_TOKEN"] = "test-token"
    @member_role = Group.find_or_create_by!(name: "member")
    @user = FactoryBot.create(:user)
    @user.join_group :member
  end

  teardown { ENV["PRETIX_API_TOKEN"] = @token }

  test "archiving the member role enqueues a sync for everyone who held it" do
    assert_enqueued_with(job: Pretix::SyncMembershipJob, args: [ @user.id ]) do
      @member_role.reload.archive("25/26")
    end
  end

  test "archiving a role that grants no member pricing enqueues nothing" do
    trained = Group.find_or_create_by!(name: "DM Trained")
    @user.join_group "DM Trained"

    assert_no_enqueued_jobs only: Pretix::SyncMembershipJob do
      trained.reload.archive("25/26")
    end
  end
end
