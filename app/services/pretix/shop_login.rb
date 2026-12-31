# frozen_string_literal: true

module Pretix
  # Which shop account a person signs in to. pretix finds it by the shop_login_id claim and then
  # copies our email onto it. See docs/pretix/membership-sync.md.
  class ShopLogin
    # Only for the shop: the value can be an old address, which no other client needs.
    def self.claim_for(user, application)
      user.pretix_login if application&.redirect_uri.to_s.include?(Settings::SHOP_HOST)
    end

    def initialize(client: Client.new)
      @client = client
    end

    # pretix refuses a login whose email another customer holds, so someone who moves to an address
    # with its own shop account must sign in to that one.
    def use_account_holding_email(user)
      customer = @client.customer_by_email(user.email)
      login = customer&.dig("external_identifier")
      return if login.blank? || login == user.pretix_login || someone_elses?(customer, user)

      user.update_columns(pretix_login_id: login, pretix_customer_identifier: customer["identifier"])
    end

    private

    def someone_elses?(customer, user)
      login = customer["external_identifier"]
      others = User.where.not(id: user.id)

      others.where(pretix_login_id: login)
            .or(others.where(pretix_login_id: nil, email: login))
            .or(others.where(pretix_customer_identifier: customer["identifier"]))
            .exists?
    end
  end
end
