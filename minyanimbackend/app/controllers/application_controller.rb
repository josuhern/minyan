class ApplicationController < ActionController::API
  # Raised when the signed-in user is not allowed to do what they asked for.
  class Forbidden < StandardError; end

  before_action :authenticate_request
  attr_reader :current_user

  rescue_from ActiveRecord::RecordNotUnique do
    render json: { error: "has already been taken" }, status: :unprocessable_content
  end

  rescue_from Forbidden do
    render json: { error: "Forbidden" }, status: :forbidden
  end

  private
    def authenticate_request
      @current_user = AuthorizeApiRequest.call(request.headers)
      render json: { error: "Not Authorized" }, status: :unauthorized unless @current_user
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
end
