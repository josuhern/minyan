class AuthenticationController < ApplicationController
  skip_before_action :authenticate_request
  limit_attempts :authenticate

  # POST /authenticate
  def authenticate
    result = AuthenticateUser.call(params[:email], params[:password])

    if result.success?
      render json: session_tokens(result.session, result.refresh_token)
    else
      render json: { error: result.errors }, status: :unauthorized
    end
  end
end
