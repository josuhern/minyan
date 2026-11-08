class AuthenticationController < ApplicationController
  skip_before_action :authenticate_request

  # POST /authenticate
  def authenticate
    result = AuthenticateUser.call(params[:email], params[:password])

    if result.success?
      render json: { auth_token: result.token }
    else
      render json: { error: result.errors }, status: :unauthorized
    end
  end
end
