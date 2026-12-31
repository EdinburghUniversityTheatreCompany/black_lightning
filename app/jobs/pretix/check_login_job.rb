# frozen_string_literal: true

module Pretix
  # After a change of email. ApplicationJob retries it.
  class CheckLoginJob < ::ApplicationJob
    queue_as :default

    class_attribute :login_builder, default: -> { ShopLogin.new }

    def self.enqueue_for(user_id)
      perform_later(user_id) if Settings.configured?
    end

    def perform(user_id)
      user = User.find_by(id: user_id)
      login_builder.call.use_account_holding_email(user) if user && Settings.configured?
    end
  end
end
