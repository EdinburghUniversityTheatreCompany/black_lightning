class Users::SessionsController < Devise::SessionsController
  # Prepended: with the form's params allowed, the first current_user would check the password.
  # The app sees Cloudflare's address, and anyone who reaches the server directly can fake the
  # visitor's, so the limit per account does not depend on it.
  with_options within: 15.minutes, only: :create, prepend: true, with: :refuse_attempt do
    rate_limit name: "visitor-account", to: 10, by: -> { "#{visitor_address} #{attempted_account}" }
    rate_limit name: "visitor", to: 100, by: -> { visitor_address }
    rate_limit name: "account", to: 50, by: -> { attempted_account }
  end

  def create
    self.resource = warden.authenticate(auth_options)

    if resource
      set_flash_message!(:notice, :signed_in)
      sign_in(resource_name, resource)
      respond_with resource, location: after_sign_in_path_for(resource)
    else
      self.resource = resource_class.new(sign_in_params)
      resource.errors.add(:base, I18n.t("devise.failure.invalid", authentication_keys: resource_class.authentication_keys.first))
      render :new, formats: :html, status: :unprocessable_entity
    end
  end

  private

  def refuse_attempt
    set_globals
    self.resource = resource_class.new
    resource.errors.add(:base, "Too many attempts to log in. Wait 15 minutes, or reset your password with the link below.")
    render :new, formats: :html, status: :too_many_requests
  end

  # An IPv6 visitor has a whole /64 to pick addresses from.
  def visitor_address
    address = IPAddr.new(request.headers["CF-Connecting-IP"].presence || request.remote_ip)
    (address.ipv6? ? address.mask(64) : address).to_s
  rescue IPAddr::Error
    request.remote_ip
  end

  # The account Devise will find: MySQL takes "míck@" for "mick@", so spellings cannot be counted.
  # Hashed otherwise: the cache table should not list who tried to log in.
  def attempted_account
    @attempted_account ||= begin
      user = params[:user]
      email = (user[:email] if user.is_a?(ActionController::Parameters)).to_s
      User.find_for_database_authentication(email:)&.id || Digest::SHA256.hexdigest(email.strip.downcase)
    end
  end
end
