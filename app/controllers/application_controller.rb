class ApplicationController < ActionController::Base
  include SubpageHelper, FormattingHelper, FlashHelper

  protect_from_forgery with: :exception
  before_action :set_paper_trail_whodunnit
  before_action :configure_permitted_parameters, if: :devise_controller?

  before_action :set_globals
  before_action :require_profile_completion!
  around_action :set_statement_timeout

  check_authorization unless: :auth_controller?

  rescue_from Exception, StandardError do |exception|
    if self.class.name.starts_with?("Doorkeeper::")
      raise exception
    end

    if Rails.env.production? || self.is_a?(Admin::TestsController) || self.is_a?(TestsController)
      report_500(exception)
    else
      # If we should not rescue, just raise the exception again.
      raise exception
    end
  end
  rescue_from CanCan::AccessDenied, with: :report_access_denied
  rescue_from ActiveRecord::RecordNotFound, ActionController::RoutingError, with: :report_404
  rescue_from ActionController::InvalidAuthenticityToken, with: :report_stale_page

  # Signing out, or in again, in another tab replaces the session's CSRF token, so a page
  # already open fails its next save.
  STALE_PAGE_MESSAGE = "This page went out of date (you signed out or in again in another tab), " \
                       "so nothing was saved. Copy anything you typed, reload the page and try again.".freeze
  STALE_FORM_MESSAGE = "The page had gone out of date (you signed out or in again in another tab), " \
                       "so nothing was saved. Please try again.".freeze

  def set_globals
    @base_url = request.protocol + request.host_with_port
    @current_path = request.path

    # A before_action, so anything derived from @title would read nil: og:title, og:url and the
    # twitter:* tags are built at render time in MetaHelper.
    @meta = {
      description: "The Bedlam Theatre is a unique, entirely student run theatre in the heart of Edinburgh.",

      "og:image" => @base_url + helpers.image_path("BedlamLogoBW.png"),

      "viewport" => "width=device-width, initial-scale=1"
    }

    @support_email = "it@bedlamtheatre.co.uk"

    @admin_site = false
  end

  ##
  # Error Reporting
  ##
  def report_500(exception)
    Honeybadger.notify(exception, context: {
      user_id: current_user&.id,
      user_email: current_user&.email,
      user_name: current_user&.name_or_email,
      path: request.fullpath,
      http_method: request.method,
      request_id: request.request_id
    }) if Rails.env.production?

    Rails.logger.warn "Caught error and redirected to 500"
    Rails.logger.error exception
    Rails.logger.error exception.backtrace

    @exception_backtrace = exception.backtrace

    render_error_page(exception, "errors/500", 500)
  end

  def report_access_denied(exception)
    render_error_page(exception, "errors/access_denied", 403)
  end

  def report_404(exception)
    render_error_page(exception, "errors/404", 404)
  end

  helper_method :index_results_partial

  private

  # The results list both the full index page and the live-search turbo_stream render.
  # Controllers sharing an index template (the event controllers) override it.
  def index_results_partial
    "#{controller_path}/#{action_name}_results"
  end

  # Live search carries q[...] params and gets the fragment. A Turbo form-submission redirect
  # (e.g. after #destroy) arrives as turbo_stream with no q params: the fragment would do nothing
  # on a page without its container and the flash would never show, so it gets the full HTML page.
  def render_index_stream_or_full(fragment:, full: "index")
    if params[:q].present?
      render fragment
    else
      render full, formats: :html, content_type: "text/html"
    end
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:account_update, keys: [ :calendar_email ])
  end

  # Expected, so not reported. A Turbo save or a fetch keeps the page and what was typed on it; a
  # plain form submit has already left it. A post from another site is not a stale page.
  def report_stale_page(exception)
    raise exception unless valid_request_origin?

    logger.info "Stale CSRF token: #{request.method} #{request.path}"

    # JSON first: a fetch that sends no Accept (*/*) gets the first format, and a redirect would
    # hand it a page.
    respond_to do |format|
      format.json { render json: { error: STALE_PAGE_MESSAGE }, status: :unprocessable_entity }
      format.turbo_stream do
        render turbo_stream: helpers.turbo_stream_action_tag(:toast, type: "error", message: STALE_PAGE_MESSAGE),
               status: :unprocessable_entity
      end
      format.html { redirect_back_or_to root_path, alert: STALE_FORM_MESSAGE }
      format.any { head :unprocessable_entity }
    end
  end

  def render_error_page(exception, template, status_code)
    discard_failed_response

    @meta = {} if @meta.nil?
    @meta["ROBOTS"] = "NOINDEX, NOFOLLOW"

    # Prepares the flash by turning all messages into arrays and merging the 'alerts' into the 'errors'.
    standardise_flash

    show_details = can?(:view_details, :errors)
    @error_messages = []
    @error_messages << exception.message.gsub(Rails.root.to_s, "") if show_details || written_for_visitors?(exception)
    @error_messages += flash[:error] if flash[:error].present?

    @error_type = exception.class if show_details

    # Errors and alerts are already rendered in the page body using the @error_summary, so we do not need to also render them as alerts.
    flash.delete(:error)
    flash.delete(:alert)

    respond_to do |type|
      type.html { render template: template, status: status_code, layout: helpers.current_environment(request.fullpath) }
      type.json { render json: { error: @error_messages.presence || [ Rack::Utils::HTTP_STATUS_CODES[status_code] ] }, status: status_code }
      type.all  { render body: nil, status: status_code }
    end
  end

  # Other messages can hold SQL, column names or someone's data.
  def written_for_visitors?(exception)
    case exception
    when CanCan::AccessDenied, ActionController::RoutingError then true
    when ActiveRecord::RecordNotFound then exception.model.nil? && exception.message != exception.class.name # Rails names the model, we never do
    else false
    end
  end

  # An action that failed while serving a file leaves its Content-Type (and maybe some bytes) on
  # the response, and respond_to raises RespondToMismatchError on a conflicting media type, so
  # the error page would become a second, unrescued exception. A leftover Content-Disposition
  # would download the page as the file, and the sandbox CSP would strip its styling.
  def discard_failed_response
    response.reset_body!
    %w[Content-Type Content-Length Content-Disposition Content-Security-Policy].each do |header|
      response.headers.delete(header)
    end
  end

  def set_statement_timeout
    ActiveRecord::Base.connection.execute("SET SESSION max_execution_time = 25000")
    yield
  rescue ActiveRecord::StatementTimeout => e
    Honeybadger.notify(e, context: {
      path: request.path,
      method: request.method,
      query_string: request.query_string,
      user_id: current_user&.id
    })
    render_error_page(e, "errors/500", 500)
  end

  def require_profile_completion!
    return unless user_signed_in?
    return if current_user.profile_complete?
    return if profile_completion_exempt_controller?

    helpers.append_to_flash(:notice, "Please complete your profile to continue.")
    redirect_to profile_completion_path
  end

  def profile_completion_exempt_controller?
    is_a?(ProfileCompletionsController) || auth_controller?
  end

  def after_sign_in_path_for(resource)
    stored_location_for(resource) || admin_path
  end

  def auth_controller?
    devise_controller? ||
    is_a?(DevAuthController) ||
    is_a?(Doorkeeper::ApplicationController)
  end
end
