require "test_helper"

# A search on a public list answers yes or no by what it returns, so a guest could read out any
# field it can reach.
class PublicSearchLeakTest < ActionDispatch::IntegrationTest
  test "a guest cannot search shows by a member's private records" do
    member = FactoryBot.create(:member)
    show = FactoryBot.create(:show, is_public: true)
    FactoryBot.create(:team_member, teamwork: show, user: member)
    link = "a[href='/shows/#{show.slug}']"

    get "/archives/shows", params: { q: { users_full_name_cont: member.full_name } }
    assert_select link

    get "/archives/shows", params: { q: { users_full_name_cont: "Nobody Of This Name" } }
    assert_select link, count: 0

    # An ignored condition leaves the show listed; one that is applied hides it.
    %w[users_groups_name_eq users_marketing_creatives_profile_contact_start users_versions_item_type_eq].each do |key|
      get "/archives/shows", params: { q: { name_eq: show.name, key => "no such value" } }
      assert_select link, { minimum: 1 }, "#{key} was applied"
    end
  end

  test "a guest cannot search shows by members-only text or the proposal" do
    show = FactoryBot.create(:show, is_public: true, members_only_text: "The code is 1234")

    %w[members_only_text_cont proposal_proposal_text_cont].each do |key|
      get "/archives/shows", params: { q: { name_eq: show.name, key => "no such value" } }
      assert_select "a[href='/shows/#{show.slug}']", { minimum: 1 }, "#{key} was applied"
    end
  end
end
