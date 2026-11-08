class ApplicationController < ActionController::API
  before_action :authenticate_request
  attr_reader :current_user

  # A concurrent insert can still hit a unique index after validation passed.
  rescue_from ActiveRecord::RecordNotUnique do
    render json: { error: "has already been taken" }, status: :unprocessable_content
  end

  private
    def authenticate_request
      @current_user = AuthorizeApiRequest.call(request.headers)
      render json: { error: "Not Authorized" }, status: :unauthorized unless @current_user
    end

    def render_not_found(message)
      render json: { error: message }, status: :not_found
    end
end
