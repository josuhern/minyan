class SessionsController < ApplicationController
  skip_before_action :authenticate_request, only: :refresh

  # POST /session/refresh — a new access token and a new refresh token for the old refresh token.
  def refresh
    session, refresh_token = Session.rotate(params[:refresh_token])
    return render_not_authorized unless session

    render json: session_tokens(session, refresh_token)
  end

  # DELETE /session — signs out this device only.
  def destroy
    current_session.destroy!
    head :no_content
  end
end
