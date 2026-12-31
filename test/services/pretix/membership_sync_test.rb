require "test_helper"

class Pretix::MembershipSyncTest < ActiveSupport::TestCase
  include HoneybadgerTestHelpers

  # Writes change its store, as they do pretix's.
  class FakeClient
    WRITE_CALLS = %i[create_membership update_membership].freeze

    attr_reader :calls

    def initialize(customers: [], memberships: [], raises: nil)
      @customers = customers
      @memberships = memberships
      @raises = raises
      @calls = []
      @next_id = 9000
    end

    def customers
      record(:customers)
      @customers.deep_dup
    end

    def customer(identifier)
      record(:customer, identifier)
      return nil if identifier.blank?

      @customers.find { |c| c["identifier"] == identifier }&.deep_dup
    end

    def customer_by_email(email)
      record(:customer_by_email, email)
      @customers.find { |customer| customer["email"].to_s.casecmp?(email.to_s) }&.deep_dup
    end

    def memberships(customer: nil, membership_type: nil)
      record(:memberships, customer, membership_type)
      @memberships.select do |membership|
        (customer.nil? || membership["customer"] == customer) &&
          (membership_type.nil? || membership["membership_type"] == membership_type)
      end.deep_dup
    end

    def create_membership(customer:, membership_type:, date_start:, date_end:)
      raise @raises if @raises

      record(:create_membership, customer, date_start, date_end)
      created = { "id" => (@next_id += 1), "customer" => customer, "membership_type" => membership_type,
                  "date_start" => date_start.iso8601, "date_end" => date_end.iso8601 }
      @memberships << created
      created.deep_dup
    end

    def update_membership(id, date_end:)
      raise @raises if @raises

      record(:update_membership, id, date_end)
      stored = @memberships.find { |membership| membership["id"] == id } or raise "no membership #{id}"
      stored["date_end"] = date_end.iso8601
      stored.deep_dup
    end

    # Only the calls that changed something in pretix.
    def writes = @calls.select { |call| WRITE_CALLS.include?(call.first) }

    def reads = @calls.reject { |call| WRITE_CALLS.include?(call.first) }

    private

    def record(*call) = @calls << call
  end

  NOW = "2026-08-26 10:00:00"

  # End of the NEXT academic year (2026/27 ends 31 Aug 2027) plus three weeks.
  HORIZON = "2027-09-21T23:59:59+01:00"

  setup do
    travel_to Time.zone.parse(NOW)
  end

  def customer_hash(email, identifier: "cust-#{email}", external_identifier: email)
    { "identifier" => identifier, "email" => email, "external_identifier" => external_identifier }
  end

  def membership_hash(id:, customer:, date_start:, date_end:,
                      membership_type: Pretix::Settings::MEMBERSHIP_TYPE_ID)
    { "id" => id, "customer" => customer, "membership_type" => membership_type,
      "date_start" => date_start, "date_end" => date_end }
  end

  def member = users(:member)

  def non_member = users(:user)

  def horizon = Time.zone.parse(HORIZON)

  # --- the horizon -----------------------------------------------------------

  test "the end date is the end of the next academic year plus three weeks" do
    assert_equal horizon, Pretix::MembershipSync.membership_end

    travel_to Time.zone.parse("2026-10-01 09:00")
    assert_equal Time.zone.parse("2028-09-21T23:59:59+01:00"), Pretix::MembershipSync.membership_end
  end

  # --- sync_user -------------------------------------------------------------

  test "creates one membership for a member who has none" do
    client = FakeClient.new(customers: [ customer_hash(member.email) ])
    sync = Pretix::MembershipSync.new(client: client)

    assert_equal :created, sync.sync_user(member)
    assert_equal [ [ :create_membership, "cust-#{member.email}", Time.zone.parse("2026-08-26 00:00"), horizon ] ],
                 client.writes
  end

  test "a life member is entitled just as a member is" do
    life_member = users(:iolanthe_faerie)
    life_member.join_group("life member")
    client = FakeClient.new(customers: [ customer_hash(life_member.email) ])

    assert_equal :created, Pretix::MembershipSync.new(client: client).sync_user(life_member)
  end

  test "extends a membership whose end date is inside the refresh window" do
    client = FakeClient.new(
      customers: [ customer_hash(member.email) ],
      memberships: [ membership_hash(id: 1, customer: "cust-#{member.email}",
                                     date_start: "2025-09-01T00:00:00+01:00",
                                     date_end: "2026-08-31T23:59:59+01:00") ]
    )

    assert_equal :extended, Pretix::MembershipSync.new(client: client).sync_user(member)
    assert_equal [ [ :update_membership, 1, horizon ] ], client.writes
  end

  test "leaves a membership that already reaches the target alone, and never moves date_start" do
    # The middle row is later than the target but inside the refresh window: it is never shortened.
    [ HORIZON, "2027-12-01T23:59:59+00:00", "2028-06-01T23:59:59+01:00" ].each do |date_end|
      client = FakeClient.new(
        customers: [ customer_hash(member.email) ],
        memberships: [ membership_hash(id: 1, customer: "cust-#{member.email}",
                                       date_start: "2024-09-01T00:00:00+01:00", date_end: date_end) ]
      )

      assert_equal :unchanged, Pretix::MembershipSync.new(client: client).sync_user(member), date_end
      assert_empty client.writes, date_end
    end
  end

  test "expires the membership of someone who has lost the group" do
    client = FakeClient.new(
      customers: [ customer_hash(non_member.email) ],
      memberships: [ membership_hash(id: 7, customer: "cust-#{non_member.email}",
                                     date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON) ]
    )

    assert_equal :expired, Pretix::MembershipSync.new(client: client).sync_user(non_member)
    assert_equal [ [ :update_membership, 7, Time.zone.now ] ], client.writes
  end

  test "does not touch a membership that has already lapsed" do
    client = FakeClient.new(
      customers: [ customer_hash(non_member.email) ],
      memberships: [ membership_hash(id: 7, customer: "cust-#{non_member.email}",
                                     date_start: "2024-09-01T00:00:00+01:00",
                                     date_end: "2025-08-31T23:59:59+01:00") ]
    )

    assert_equal :unchanged, Pretix::MembershipSync.new(client: client).sync_user(non_member)
    assert_empty client.writes
  end

  test "collapses duplicates onto the record with the earliest date_start" do
    identifier = "cust-#{member.email}"
    client = FakeClient.new(
      customers: [ customer_hash(member.email) ],
      memberships: [
        membership_hash(id: 2, customer: identifier, date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON),
        membership_hash(id: 1, customer: identifier, date_start: "2023-09-01T00:00:00+01:00", date_end: HORIZON),
        membership_hash(id: 3, customer: identifier, date_start: "2026-01-05T00:00:00+00:00", date_end: HORIZON)
      ]
    )

    assert_equal :deduplicated, Pretix::MembershipSync.new(client: client).sync_user(member)
    # The widest window (id 1) survives untouched; the other two are expired now.
    assert_equal [ [ :update_membership, 2, Time.zone.now ], [ :update_membership, 3, Time.zone.now ] ],
                 client.writes.sort_by { |call| call[1] }
  end

  test "ignores memberships of another type" do
    client = FakeClient.new(
      customers: [ customer_hash(member.email) ],
      memberships: [ membership_hash(id: 1, customer: "cust-#{member.email}", membership_type: 99,
                                     date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON) ]
    )

    assert_equal :created, Pretix::MembershipSync.new(client: client).sync_user(member)
    assert_equal 1, client.writes.size
    assert_equal :create_membership, client.writes.first.first
  end

  test "a member who has never logged into pretix has no customer to sync" do
    client = FakeClient.new(customers: [ customer_hash("someone.else@example.com") ])

    assert_equal :no_customer, Pretix::MembershipSync.new(client: client).sync_user(member)
    assert_empty client.writes
  end

  # A native pretix account (password, not SSO) has no external_identifier, so its
  # own email is the only handle. Safe because both paths resolve a customer the
  # same way.
  test "a native account with no SSO identity is matched on its own email" do
    client = FakeClient.new(customers: [ customer_hash(member.email, external_identifier: nil) ])

    assert_equal :created, Pretix::MembershipSync.new(client: client).sync_user(member)
  end

  # --- the safety bias -------------------------------------------------------

  # An invisible row would mint a second membership.
  test "an unreadable date_start writes nothing, either way" do
    { non_member => nil, member => "not a date" }.each do |user, date_start|
      client = FakeClient.new(
        customers: [ customer_hash(user.email) ],
        memberships: [ membership_hash(id: 4, customer: "cust-#{user.email}",
                                       date_start: date_start, date_end: HORIZON) ]
      )

      assert_equal :ambiguous, Pretix::MembershipSync.new(client: client).sync_user(user)
      assert_empty client.writes
    end
  end

  test "an unrecognised customer is never expired" do
    client = FakeClient.new(
      customers: [ customer_hash("ghost@example.com") ],
      memberships: [ membership_hash(id: 5, customer: "cust-ghost@example.com",
                                     date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON) ]
    )

    counts = Pretix::MembershipSync.new(client: client).reconcile_all

    assert_equal 1, counts[:no_user]
    assert_empty client.writes
  end

  test "an anonymized customer, with no identity of any kind, is never expired" do
    anonymized = customer_hash(non_member.email, external_identifier: nil).merge("email" => nil)
    client = FakeClient.new(
      customers: [ anonymized ],
      memberships: [ membership_hash(id: 6, customer: "cust-#{non_member.email}",
                                     date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON) ]
    )

    counts = Pretix::MembershipSync.new(client: client).reconcile_all

    assert_equal 1, counts[:no_identifier]
    assert_empty client.writes
  end

  # --- the stored customer link ----------------------------------------------
  # The link records what the email match found, so a later email change still resolves.

  test "a member who changed their email is still found, through the stored link" do
    member.update_column(:pretix_customer_identifier, "cust-old")
    # The customer carries the address they first signed in with; the user no longer does.
    client = FakeClient.new(customers: [ customer_hash("old@example.com", identifier: "cust-old") ])

    assert_equal :created, Pretix::MembershipSync.new(client: client).sync_user(member)
    assert_equal [ :customer ], client.reads.map(&:first).grep(/customer/), "email lookup must not be needed"
  end

  test "a link that still resolves is left alone, even beside a second account" do
    # Two pretix accounts for one person (an @sms.ed.ac.uk one and its rewritten
    # @ed.ac.uk twin): whichever the loop reaches second would re-point the link if
    # nothing stopped it.
    member.update_column(:pretix_customer_identifier, "cust-linked")
    client = FakeClient.new(
      customers: [
        customer_hash(member.email, identifier: "cust-linked"),
        customer_hash(member.email, identifier: "cust-twin")
      ],
      memberships: [
        membership_hash(id: 1, customer: "cust-linked", date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON),
        membership_hash(id: 2, customer: "cust-twin", date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON)
      ]
    )

    Pretix::MembershipSync.new(client: client).reconcile_all

    assert_equal "cust-linked", member.reload.pretix_customer_identifier
  end

  test "a blank or stale link is (re)pointed at the customer found by email" do
    # A stale link left alone would cost a doomed lookup before the email one, forever.
    [ nil, "cust-gone" ].each do |link|
      member.update_column(:pretix_customer_identifier, link)
      client = FakeClient.new(customers: [ customer_hash(member.email) ])

      assert_equal :created, Pretix::MembershipSync.new(client: client).sync_user(member)
      assert_equal "cust-#{member.email}", member.reload.pretix_customer_identifier
    end
  end

  test "a customer already claimed by another user does not steal the link" do
    other = FactoryBot.create(:user, email: "other@example.com")
    other.update_column(:pretix_customer_identifier, "cust-#{member.email}")
    client = FakeClient.new(customers: [ customer_hash(member.email) ])

    Pretix::MembershipSync.new(client: client).sync_user(member)

    assert_nil member.reload.pretix_customer_identifier
    assert_equal "cust-#{member.email}", other.reload.pretix_customer_identifier
  end

  test "the stored link beats the email when they name different users" do
    member.update_column(:pretix_customer_identifier, "cust-x")
    client = FakeClient.new(customers: [ customer_hash(non_member.email, identifier: "cust-x") ])

    counts = Pretix::MembershipSync.new(client: client).reconcile_all

    assert_equal 1, counts[:created], "the linked member is the one resolved, not the emailed non-member"
  end

  test "an anonymized customer is still resolved through its stored link" do
    # It keeps neither email nor external_identifier, so the link is the only handle left.
    member.update_column(:pretix_customer_identifier, "cust-x")
    client = FakeClient.new(customers: [ { "identifier" => "cust-x", "email" => nil, "external_identifier" => nil } ])

    counts = Pretix::MembershipSync.new(client: client).reconcile_all

    assert_equal 1, counts[:created]
  end

  # --- reconcile_all ---------------------------------------------------------

  test "reads memberships per customer, never from one list of the whole shop" do
    client = FakeClient.new(
      customers: [ customer_hash(member.email), customer_hash(non_member.email), customer_hash("ghost@example.com") ],
      memberships: [ membership_hash(id: 1, customer: "cust-#{non_member.email}",
                                     date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON) ]
    )

    counts = Pretix::MembershipSync.new(client: client).reconcile_all

    assert_equal 1, counts[:created]
    assert_equal 1, counts[:expired]
    assert_equal 1, counts[:no_user]

    # One customer list, then one membership read per customer that RESOLVES TO A
    # USER (the ghost costs none). Slicing one whole-shop list is what this forbids:
    # pretix pages it with no unique tiebreaker and drops rows.
    reads = client.reads.map(&:first)
    assert_equal 1, reads.count(:customers)
    assert_equal 2, reads.count(:memberships), "one per resolvable customer"
    assert_equal :customers, reads.first
  end

  test "a shop that is already correct gets no writes" do
    client = FakeClient.new(
      customers: [ customer_hash(member.email) ],
      memberships: [ membership_hash(id: 1, customer: "cust-#{member.email}",
                                     date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON) ]
    )

    counts = Pretix::MembershipSync.new(client: client).reconcile_all

    assert_equal 1, counts[:unchanged]
    assert_empty client.writes
  end

  # Memberships are read per customer, so a write moves nothing paged: nothing to re-read for.
  test "reads the shop once, even when it writes" do
    identifier = "cust-#{member.email}"
    client = FakeClient.new(
      customers: [ customer_hash(member.email) ],
      memberships: [
        membership_hash(id: 1, customer: identifier, date_start: "2023-09-01T00:00:00+01:00",
                        date_end: "2026-08-31T23:59:59+01:00"),
        membership_hash(id: 2, customer: identifier, date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON)
      ]
    )

    counts = Pretix::MembershipSync.new(client: client).reconcile_all

    assert_equal 1, counts[:extended]
    assert_equal 1, counts[:duplicates_expired]
    assert_equal 2, client.writes.size
    assert_equal 1, client.reads.count { |call| call.first == :customers }
  end

  # --- the two paths cannot drift --------------------------------------------

  test "sync_user and reconcile_all make exactly the same writes" do
    shop = lambda do
      FakeClient.new(
        customers: [ customer_hash(member.email), customer_hash(non_member.email) ],
        memberships: [
          membership_hash(id: 1, customer: "cust-#{member.email}", date_start: "2025-09-01T00:00:00+01:00",
                          date_end: "2026-08-31T23:59:59+01:00"),
          membership_hash(id: 2, customer: "cust-#{non_member.email}",
                          date_start: "2025-09-01T00:00:00+01:00", date_end: HORIZON)
        ]
      )
    end

    per_user = shop.call
    sync = Pretix::MembershipSync.new(client: per_user)
    sync.sync_user(member)
    sync.sync_user(non_member)

    whole_shop = shop.call
    Pretix::MembershipSync.new(client: whole_shop).reconcile_all

    assert_equal [ [ :update_membership, 1, horizon ], [ :update_membership, 2, Time.zone.now ] ],
                 per_user.writes.sort_by { |call| call[1] }
    assert_equal per_user.writes.sort_by { |call| call[1] }, whole_shop.writes.sort_by { |call| call[1] }
  end

  # --- failures --------------------------------------------------------------

  test "an API failure is reported and counted, not raised" do
    client = FakeClient.new(customers: [ customer_hash(member.email) ],
                            raises: Pretix::Client::Error.new("pretix said no"))

    notices = capture_honeybadger_notices do
      assert_equal :failed, Pretix::MembershipSync.new(client: client).sync_user(member)
    end

    assert_equal 1, notices.size
  end

  test "suppressed writes are counted, not reported" do
    client = FakeClient.new(customers: [ customer_hash(member.email) ],
                            raises: Pretix::Client::WritesSuppressedError.new)

    notices = capture_honeybadger_notices do
      assert_equal :suppressed, Pretix::MembershipSync.new(client: client).sync_user(member)
    end

    assert_empty notices
  end

  test "an auth failure aborts the whole run rather than being counted per customer" do
    client = FakeClient.new(customers: [ customer_hash(member.email) ],
                            raises: Pretix::Client::AuthError.new("401"))

    assert_raises(Pretix::Client::AuthError) { Pretix::MembershipSync.new(client: client).reconcile_all }
  end

  # --- people whose address changed --------------------------------------------

  def move(user, address)
    user.skip_reconfirmation!
    user.update!(email: address)
  end

  test "a member who changed address is found by their first login, linked or not" do
    old = member.email
    move member, "new@example.com"
    [ old, "new@example.com" ].each do |shop_email| # pretix learns the new address at the next login
      member.update_column(:pretix_customer_identifier, nil)
      client = FakeClient.new(customers: [ customer_hash(shop_email, identifier: "FIRST", external_identifier: old) ])
      assert_equal :created, Pretix::MembershipSync.new(client: client).sync_user(member.reload), shop_email

      member.update_column(:pretix_customer_identifier, nil)
      client = FakeClient.new(customers: [ customer_hash(shop_email, identifier: "FIRST", external_identifier: old) ])
      assert_equal 1, Pretix::MembershipSync.new(client: client).reconcile_all[:created], shop_email
    end
  end

  test "whoever takes a freed address does not get the first person's shop account" do
    old = non_member.email
    move non_member, "new@example.com"
    taker = FactoryBot.create(:member, email: old)
    client = FakeClient.new(customers: [ customer_hash(old, identifier: "FIRST") ])

    assert_equal :no_identifier, Pretix::MembershipSync.new(client: client).sync_user(taker)
    Pretix::MembershipSync.new(client: client).reconcile_all
    assert_empty client.writes
    assert_equal "FIRST", non_member.reload.pretix_customer_identifier
  end

  test "the reconcile keeps the first account of someone who moved before logins were kept" do
    member.update_columns(email: "new@example.com", pretix_customer_identifier: "FIRST")
    customers = [ customer_hash("Old@example.com", identifier: "FIRST") ]
    Pretix::MembershipSync.new(client: FakeClient.new(customers: customers)).reconcile_all

    assert_equal "Old@example.com", member.reload.pretix_login
  end

  test "the reconcile keeps an sms account, which the ed.ac.uk address does not open" do
    member.update_columns(email: "s1234567@ed.ac.uk", pretix_customer_identifier: "FIRST")
    sms = customer_hash("s1234567@sms.ed.ac.uk", identifier: "FIRST")
    Pretix::MembershipSync.new(client: FakeClient.new(customers: [ sms ])).reconcile_all
    assert_equal "s1234567@sms.ed.ac.uk", member.reload.pretix_login

    member.update_column(:pretix_login_id, nil)
    twin = customer_hash("s1234567@ed.ac.uk", identifier: "SECOND")
    Pretix::MembershipSync.new(client: FakeClient.new(customers: [ sms, twin ])).reconcile_all
    assert_equal "s1234567@ed.ac.uk", member.reload.pretix_login
  end

  test "the reconcile does not hand out an address that is someone else's now" do
    member.update_columns(email: "new@example.com", pretix_customer_identifier: "FIRST")
    FactoryBot.create(:user, email: "old@example.com")
    Pretix::MembershipSync.new(client: FakeClient.new(customers: [ customer_hash("old@example.com", identifier: "FIRST") ])).reconcile_all

    assert_equal "new@example.com", member.reload.pretix_login
  end

  test "someone who opened a second account under the new address uses that one from then on" do
    member.update_columns(email: "new@example.com", pretix_customer_identifier: "FIRST", pretix_login_id: "old@example.com")
    client = FakeClient.new(customers: [ customer_hash("old@example.com", identifier: "FIRST"),
                                         customer_hash("new@example.com", identifier: "SECOND") ])
    Pretix::MembershipSync.new(client: client).reconcile_all

    assert_equal [ "new@example.com", "SECOND" ], [ member.reload.pretix_login, member.pretix_customer_identifier ]
    assert_includes client.writes.pluck(1), "SECOND"
  end

  test "a newcomer's login is not switched to the account that still shows their address" do
    old = non_member.email
    move non_member, "new@example.com"
    taker = FactoryBot.create(:member, email: old)
    own = taker.pretix_login
    Pretix::MembershipSync.new(client: FakeClient.new(customers: [ customer_hash(old, identifier: "FIRST") ])).reconcile_all

    assert_equal own, taker.reload.pretix_login
  end
end
