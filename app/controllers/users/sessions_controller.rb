class Users::SessionsController < Devise::SessionsController
  # Prepended: with the form's params allowed, the first current_user would check the password.
  # The app sees Cloudflare's address, and anyone who reaches the server directly can fake the
  # visitor's, so the limit per account does not depend on it.
  with_options within: 15.minutes, only: :create, prepend: true, with: :refuse_attempt do
    rate_limit name: "visitor-account", to: 10, by: -> { "#{visitor_address} #{attempted_email}" }
    rate_limit name: "visitor", to: 100, by: -> { visitor_address }
    rate_limit name: "account", to: 50, by: -> { attempted_email }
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
      render :new, status: :unprocessable_entity
    end
  end

  private

  def refuse_attempt
    set_globals
    self.resource = resource_class.new
    resource.errors.add(:base, "Too many attempts to log in. Wait 15 minutes, or reset your password with the link below.")
    render :new, status: :too_many_requests
  end

  def visitor_address = request.headers["CF-Connecting-IP"].presence || request.remote_ip

  # Hashed: the cache table should not list who tried to log in.
  def attempted_email
    user = params[:user]
    email = user[:email] if user.is_a?(ActionController::Parameters)
    Digest::SHA256.hexdigest(User.normalize_value_for(:email, email.to_s.strip.downcase).to_s)
  end
end
