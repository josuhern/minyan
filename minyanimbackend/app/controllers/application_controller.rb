class ApplicationController < ActionController::API
  # Raised when the signed-in user is not allowed to do what they asked for.
  class Forbidden < StandardError; end

  # Sign-in and "forgot password" accept 10 attempts per 3 minutes from one address. The count lives
  # in this store (one per server process), not in Rails.cache, which is a null store in tests.
  RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new

  before_action :authenticate_request
  attr_reader :current_session

  # Two requests that pass a uniqueness validation at the same moment meet the database's unique
  # index. The second gets the model's error shape for the column, as if the validation had refused it
  # (`{ "email": ["has already been taken"] }`).
  rescue_from ActiveRecord::RecordNotUnique do |error|
    column = error.message[/Key \((\w+)\)=/, 1]
    render json: column ? { column => [ "has already been taken" ] } : { error: "has already been taken" },
           status: :unprocessable_content
  end

  rescue_from Forbidden do
    render json: { error: "Forbidden" }, status: :forbidden
  end

  def self.limit_attempts(action)
    rate_limit to: 10, within: 3.minutes, by: -> { request.remote_ip }, store: RATE_LIMIT_STORE, name: action.to_s,
               with: -> { render json: { error: "Too many attempts" }, status: :too_many_requests }, only: action
  end

  def current_user = current_session&.user

  private
    def authenticate_request
      @current_session = AuthorizeApiRequest.call(request.headers)
      render_not_authorized unless @current_session
    end

    def render_not_authorized
      render json: { error: "Not Authorized" }, status: :unauthorized
    end

    # Permissions always come from the token's user, never from ids sent by the client.
    def authorize!(allowed)
      raise Forbidden unless allowed
    end

    def require_root
      authorize! current_user.root?
    end

    def render_not_found(message)
      render json: { error: message }, status: :not_found
    end

    # The answer of every route that signs somebody in: a 15-minute access token for the session,
    # and its refresh token.
    def session_tokens(session, refresh_token)
      user = session.user
      access_token = JsonWebToken.encode(user_id: user.id, user_type_id: user.user_type_id,
                                         synagogue_id: user.synagogue_id, session_id: session.id)
      { auth_token: access_token, refresh_token: refresh_token, expires_in: JsonWebToken::LIFETIME.to_i }
    end
end
